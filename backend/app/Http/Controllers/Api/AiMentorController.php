<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AiChatMessage;
use App\Models\FinancialProfile;
use App\Models\Transaction;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;

// Key-free mentor endpoint: rule-based replies from real MySQL data.
// No external AI API / API key required.
class AiMentorController extends Controller
{
    public function chat(Request $request)
    {
        $data = $request->validate([
            'message' => 'required|string|max:1000',
        ]);

        $context = $this->buildContext($request->user()->id, $request->user()->name ?? '');

        return response()->json($this->fallback($data['message'], $context) + ['mode' => 'rule-based']);
    }

    public function history(Request $request)
    {
        return response()->json(
            AiChatMessage::where('user_id', $request->user()->id)
                ->orderBy('created_at')
                ->limit(100)
                ->get()
        );
    }

    public function saveMessage(Request $request)
    {
        $data = $request->validate([
            'role' => 'required|in:user,assistant,system',
            'content' => 'required|string|max:5000',
            'suggestions' => 'nullable|array',
            'suggestions.*' => 'string|max:200',
        ]);

        $message = AiChatMessage::create([
            'user_id' => $request->user()->id,
            'role' => $data['role'],
            'content' => $data['content'],
            'suggestions' => $data['suggestions'] ?? null,
        ]);

        return response()->json($message, 201);
    }

    public function clearHistory(Request $request)
    {
        AiChatMessage::where('user_id', $request->user()->id)->delete();
        return response()->json(['message' => 'Cleared']);
    }

    private function buildContext(int $userId, string $userName): array
    {
        $profile = FinancialProfile::where('user_id', $userId)->first();
        $today = Carbon::today();

        $monthlySalary = $profile->monthly_salary ?? 0;
        $fixedExpenses = $profile->fixed_expenses ?? 0;
        $savingsGoal = $profile->savings_goal ?? 0;
        $variableBudget = max(0, $monthlySalary - $fixedExpenses - $savingsGoal);

        $spentToday = (int) Transaction::where('user_id', $userId)->where('type', 'expense')->whereDate('occurred_at', $today)->sum('amount');
        $spentBeforeToday = (int) Transaction::where('user_id', $userId)->where('type', 'expense')
            ->whereYear('occurred_at', $today->year)
            ->whereMonth('occurred_at', $today->month)
            ->whereDate('occurred_at', '<', $today->toDateString())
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
