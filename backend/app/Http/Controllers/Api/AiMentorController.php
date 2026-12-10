<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AiChatMessage;
use App\Models\Conversation;
use App\Models\Debt;
use App\Models\FinancialProfile;
use App\Models\Transaction;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

// Mentor endpoint: Gemini LLM when GEMINI_API_KEY is set in .env,
// otherwise rule-based fallback from real MySQL data.
class AiMentorController extends Controller
{
    private const MODELS = [
        'gemini-flash-lite-latest' => 'Flash Lite (Fast)',
        'gemini-flash-latest' => 'Flash Latest',
        'gemini-2.5-flash' => '2.5 Flash',
        'gemini-2.5-flash-lite' => '2.5 Flash Lite',
        'gemini-3.5-flash' => '3.5 Flash',
        'gemini-3.5-flash-lite' => '3.5 Flash Lite',
        'gemini-3.6-flash' => '3.6 Flash',
        'gemini-3.7-flash' => '3.7 Flash',
        'gemini-3.8-flash' => '3.8 Flash',
        'gemini-3-flash-preview' => '3 Flash Preview',
        'gemini-3.1-flash-lite' => '3.1 Flash Lite',
        'gemini-3.1-flash-lite-preview' => '3.1 Flash Lite Preview',
        'gemini-pro-latest' => 'Pro Latest',
        'gemini-2.5-pro' => '2.5 Pro',
        'gemini-3.1-pro-preview' => '3.1 Pro Preview',
        'gemma-4-31b-it' => 'Gemma 4 31B',
        'gemma-4-26b-a4b-it' => 'Gemma 4 26B',
        'gemini-omni-flash-preview' => 'Omni Flash Preview',
    ];
    public function models()
    {
        return response()->json([
            'default' => config('services.gemini.model', 'gemini-flash-lite-latest'),
            'models' => collect(self::MODELS)
                ->map(fn ($label, $id) => ['id' => $id, 'label' => $label])
                ->values(),
        ]);
    }

    public function chat(Request $request)
    {
        $data = $request->validate([
            'message' => 'required|string|max:1000',
            'model' => 'nullable|string|max:100',
            'conversation_id' => 'nullable|integer',
        ]);

        $context = $this->buildContext($request->user()->id, $request->user()->name ?? '');

        $allowedModels = array_keys(self::MODELS);
        $requestedModel = $data['model'] ?? null;
        $model = ($requestedModel && in_array($requestedModel, $allowedModels, true))
            ? $requestedModel
            : config('services.gemini.model', 'gemini-flash-lite-latest');

        $apiKey = config('services.gemini.key');
        if ($apiKey) {
            $llm = $this->geminiChat($request, $data['message'], $context, $apiKey, $model);
            if ($llm) {
                return response()->json($llm + ['mode' => 'gemini']);
            }
        }

        return response()->json($this->fallback($data['message'], $context) + ['mode' => 'rule-based']);
    }

    public function history(Request $request)
    {
        $query = AiChatMessage::where('user_id', $request->user()->id);

        // Context-window management: frontend asks for one conversation,
        // backend returns its recent messages only (latest 100).
        if ($request->filled('conversation_id')) {
            $query->where('conversation_id', (int) $request->input('conversation_id'));
        }

        return response()->json(
            $query->orderBy('created_at')->limit(100)->get()
        );
    }

    public function saveMessage(Request $request)
    {
        $data = $request->validate([
            'role' => 'required|in:user,assistant,system',
            'content' => 'required|string|max:5000',
            'suggestions' => 'nullable|array',
            'suggestions.*' => 'string|max:200',
            'conversation_id' => 'nullable|integer',
        ]);

        $conversationId = $data['conversation_id'] ?? null;
        if ($conversationId) {
            $owned = Conversation::where('user_id', $request->user()->id)
                ->whereKey($conversationId)
                ->exists();
            if (!$owned) {
                abort(403, 'Forbidden');
            }
        } else {
            // Auto-create conversation from the first user message.
            $title = mb_strlen($data['content']) > 40
                ? mb_substr($data['content'], 0, 40) . '…'
                : $data['content'];
            $conversationId = Conversation::create([
                'user_id' => $request->user()->id,
                'title' => $title,
            ])->id;
        }

        $message = AiChatMessage::create([
            'user_id' => $request->user()->id,
            'conversation_id' => $conversationId,
            'role' => $data['role'],
            'content' => $data['content'],
            'suggestions' => $data['suggestions'] ?? null,
        ]);
        Conversation::whereKey($conversationId)->update(['updated_at' => now()]);

        return response()->json($message, 201);
    }

    public function destroyMessage(Request $request, AiChatMessage $message)
    {
        if ((int) $message->user_id !== (int) $request->user()->id) {
            abort(403, 'Forbidden');
        }
        $message->delete();
        return response()->json(['message' => 'Deleted']);
    }

    public function clearHistory(Request $request)
    {
        if ($request->filled('conversation_id')) {
            $conversation = Conversation::where('user_id', $request->user()->id)
                ->whereKey((int) $request->input('conversation_id'))
                ->first();
            if ($conversation) {
                $conversation->messages()->delete();
                $conversation->delete();
            }
        } else {
            AiChatMessage::where('user_id', $request->user()->id)->delete();
            Conversation::where('user_id', $request->user()->id)->delete();
        }
        return response()->json(['message' => 'Cleared']);
    }

    private function geminiChat(Request $request, string $message, array $context, string $apiKey, string $model, bool $isFallback = false): ?array
    {
        try {

            // Conversation context: recent messages of this conversation (window = last 10).
            $contents = [];
            if ($request->filled('conversation_id')) {
                $history = AiChatMessage::where('user_id', $request->user()->id)
                    ->where('conversation_id', (int) $request->input('conversation_id'))
                    ->orderByDesc('created_at')
                    ->limit(10)
                    ->get()
                    ->reverse();
                foreach ($history as $m) {
                    $contents[] = [
                        'role' => $m->role === 'assistant' ? 'model' : 'user',
                        'parts' => [['text' => $m->content]],
                    ];
                }
            }

            $contents[] = [
                'role' => 'user',
                'parts' => [[
                    'text' => 'Financial context (JSON, amounts in BDT): '
                        . json_encode($context, JSON_UNESCAPED_UNICODE)
                        . PHP_EOL . 'User message: ' . $message,
                ]],
            ];

            $payload = [
                    'system_instruction' => [
                        'parts' => [[
                            'text' => 'You are TakaMate, a friendly personal financial mentor for a Bangladeshi user. '
                                . 'Reply in the same language as the user (Bangla script, Banglish Latin, or English). Keep it short, practical and warm. '
                                . 'Use ONLY numbers from the financial context JSON. Never invent amounts, dates or transactions. '
                                . 'If needed data is missing, say what is needed instead of guessing. '
                                . 'For spending advice today, consider remaining budget, recent category spending and any prepaid purchases in history. '
                                . 'You CANNOT add, edit or delete transactions yourself, and never claim that you added or updated anything, and never invent totals that are not in the context. '
                                . 'If the user asks to add an expense, reply asking them to write it like "500 tk current bill add koro" — the app will add it automatically when they write in that format. '
                                . 'Return JSON only: {"reply":"...","suggestions":["...","...","..."]} with max 3 short actionable suggestions in the user language.',
                        ]],
                    ],
                    'contents' => $contents,
                    'generationConfig' => [
                        'temperature' => 0.7,
                        'maxOutputTokens' => 500,
                        'responseMimeType' => 'application/json',
                    ],
                ];

            // Rotate through candidate models: selected first, then defaults.
            // Handles 503 (overloaded) and timeouts per model, time-boxed.
            $candidates = array_values(array_unique([
                $model,
                config('services.gemini.model', 'gemini-flash-lite-latest'),
                'gemini-3.5-flash-lite',
                'gemini-3.1-flash-lite',
            ]));

            foreach ($candidates as $candidate) {
                for ($attempt = 0; $attempt < 2; $attempt++) {
                    try {
                        $response = Http::timeout(15)
                            ->withHeaders(['x-goog-api-key' => $apiKey, 'Content-Type' => 'application/json'])
                            ->post("https://generativelanguage.googleapis.com/v1beta/models/{$candidate}:generateContent", $payload);
                    } catch (\Throwable $e) {
                        Log::warning('Gemini mentor error', ['error' => $e->getMessage(), 'model' => $candidate]);
                        break;
                    }

                    if ($response->successful()) {
                        Log::info('Gemini OK', ['model' => $candidate]);
                        $text = $response->json('candidates.0.content.parts.0.text');
                        $parsed = json_decode(trim((string) $text), true);
                        if (!is_array($parsed) || empty($parsed['reply']) || !is_string($parsed['reply'])) {
                            break;
                        }
                        $suggestions = array_values(array_filter(array_map(
                            fn ($s) => is_string($s) ? trim($s) : '',
                            (array) ($parsed['suggestions'] ?? [])
                        )));
                        return [
                            'reply' => $parsed['reply'],
                            'suggestions' => array_slice($suggestions, 0, 3),
                        ];
                    }

                    Log::warning('Gemini API failed', ['status' => $response->status(), 'model' => $candidate, 'body' => $response->body()]);
                    if ($response->status() !== 503) {
                        break;
                    }
                    sleep(1);
                }
            }

            return null;
        } catch (\Throwable $e) {
            Log::warning('Gemini mentor error', ['error' => $e->getMessage(), 'model' => $model]);
            return null;
        }
    }

    private function buildContext(int $userId, string $userName): array
    {
        $profile = FinancialProfile::where('user_id', $userId)->first();
        $today = Carbon::today('Asia/Dhaka');

        $monthlySalary = $profile->monthly_salary ?? 0;
        $fixedExpenses = $profile->fixed_expenses ?? 0;
        $savingsGoal = $profile->savings_goal ?? 0;
        $variableBudget = max(0, $monthlySalary - $fixedExpenses - $savingsGoal);

        $dayStartUtc = $today->copy()->startOfDay()->utc()->toDateTimeString();
        $dayEndUtc = $today->copy()->endOfDay()->utc()->toDateTimeString();
        $monthStartUtc = $today->copy()->startOfMonth()->utc()->toDateTimeString();
        $spentToday = (int) Transaction::where('user_id', $userId)->where('type', 'expense')
            ->whereBetween('occurred_at', [$dayStartUtc, $dayEndUtc])
            ->sum('amount');
        $spentBeforeToday = (int) Transaction::where('user_id', $userId)->where('type', 'expense')
            ->where('occurred_at', '>=', $monthStartUtc)
            ->where('occurred_at', '<', $dayStartUtc)
            ->sum('amount');

        $daysLeft = max(1, $today->daysInMonth - $today->day + 1);
        $todayBaseLimit = max(0, (int) ceil(($variableBudget - $spentBeforeToday) / $daysLeft));
        $overspent = max(0, $spentToday - $todayBaseLimit);
        $tomorrowRecoverTarget = max(0, $todayBaseLimit - $overspent);

        $categoryTotals = Transaction::where('user_id', $userId)->where('type', 'expense')
            ->whereYear('occurred_at', $today->year)
            ->whereMonth('occurred_at', $today->month)
            ->groupBy('category')
            ->selectRaw('category, SUM(amount) as total')
            ->orderByDesc('total')
            ->limit(5)
            ->get()
            ->map(fn ($r) => ['category' => $r->category, 'total' => (int) $r->total])
            ->toArray();

        $recent = Transaction::where('user_id', $userId)
            ->orderByDesc('occurred_at')
            ->limit(10)
            ->get(['title', 'category', 'amount', 'occurred_at'])
            ->toArray();

        return [
            'user_name' => $userName,
            'profile_set' => $profile !== null,
            'monthly_salary' => $monthlySalary,
            'fixed_expenses' => $fixedExpenses,
            'savings_goal' => $savingsGoal,
            'variable_budget' => $variableBudget,
            'today' => [
                'date' => $today->toDateString(),
                'base_limit' => $todayBaseLimit,
                'spent' => $spentToday,
                'overspent' => $overspent,
                'tomorrow_recover_target' => $tomorrowRecoverTarget,
            ],
            'category_totals_this_month' => $categoryTotals,
            'recent_transactions' => $recent,
            'debts' => Debt::where('user_id', $userId)
                ->orderByRaw('due_date IS NULL, due_date ASC')
                ->limit(10)
                ->get(['person_name', 'direction', 'remaining_paisa', 'due_date', 'status'])
                ->map(fn ($d) => [
                    'person' => $d->person_name,
                    'direction' => $d->direction, // lent = they owe you, borrowed = you owe them
                    'remaining_bdt' => intdiv((int) $d->remaining_paisa, 100),
                    'due_date' => $d->due_date?->toDateString(),
                    'status' => $d->status,
                ])
                ->toArray(),
        ];
    }

    private function fallback(string $message, array $context): array
    {
        $q = mb_strtolower($message);
        $today = $context['today'];
        $topCategory = $context['category_totals_this_month'][0]['category'] ?? null;

        if (!$context['profile_set']) {
            return [
                'reply' => 'Age Profile tab-e monthly income, fixed expenses ar savings goal set korun. Tahole ami apnar budget onujayi guide korte parbo.',
                'suggestions' => ['Profile kivabe set korbo?', 'Aj koto khoroch korte pari?'],
            ];
        }

        if (str_contains($q, 'plan') || str_contains($q, 'প্ল্যান') || str_contains($q, 'kalke') || str_contains($q, 'adjust')) {
            if ($today['overspent'] > 0) {
                return [
                    'reply' => "Kal ৳{$today['tomorrow_recover_target']} rakhlei ajer ৳{$today['overspent']} beshi khoroch adjust hobe.",
                    'suggestions' => ['Kon khate beshi khoroch hoyeche?', 'Aj ar koto khoroch korte pari?'],
                ];
            }
            return [
                'reply' => 'Apni ekhon on-track achen. Ajker limit mene chollei savings goal thik thakbe.',
                'suggestions' => ['Savings goal koto?', 'Aj ar koto khoroch korte pari?'],
            ];
        }

        if (str_contains($q, 'save') || str_contains($q, 'সেভ') || str_contains($q, 'savings') || str_contains($q, 'saving') || str_contains($q, 'sonchoi') || str_contains($q, 'shonchoi')) {
            return [
                'reply' => "Apnar monthly savings goal ৳{$context['savings_goal']}. Variable budget ৳{$context['variable_budget']}.",
                'suggestions' => ['Aj koto khoroch korte pari?', 'Plan dekhao'],
            ];
        }

        if ($today['overspent'] > 0) {
            $reply = "Aj limit chilo ৳{$today['base_limit']}, khoroch ৳{$today['spent']}. ৳{$today['overspent']} beshi hoyeche. Kal ৳{$today['tomorrow_recover_target']} rakhlei adjust hobe.";
            $suggestions = ['Kal er plan dekhao', 'Aj ar koto khoroch korte pari?'];
        } else {
            $remaining = max(0, $today['base_limit'] - $today['spent']);
            $reply = $topCategory
                ? "Aj limit ৳{$today['base_limit']}, khoroch ৳{$today['spent']}. Ei mashe $topCategory khate beshi khoroch hocche."
                : "Aj limit ৳{$today['base_limit']}, khoroch ৳{$today['spent']}. Baki ache ৳$remaining.";
            $suggestions = ['Plan dekhao', 'Savings goal koto?'];
        }

        return ['reply' => $reply, 'suggestions' => $suggestions];
    }
}
