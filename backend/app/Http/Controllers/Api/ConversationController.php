<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Conversation;
use Illuminate\Http\Request;

class ConversationController extends Controller
{
    public function index(Request $request)
    {
        return response()->json(
            Conversation::where('user_id', $request->user()->id)
                ->withCount('messages')
                ->orderByDesc('updated_at')
                ->limit(30)
                ->get()
        );
    }

    public function store(Request $request)
    {
        $data = $request->validate([
            'title' => 'nullable|string|max:255',
        ]);

        $conversation = Conversation::create([
            'user_id' => $request->user()->id,
            'title' => $data['title'] ?? 'New chat',
        ]);

        return response()->json($conversation, 201);
    }

    public function destroy(Request $request, Conversation $conversation)
    {
        if ((int) $conversation->user_id !== (int) $request->user()->id) {
            abort(403, 'Forbidden');
        }
        $conversation->messages()->delete();
        $conversation->delete();
        return response()->json(['message' => 'Deleted']);
    }
}
