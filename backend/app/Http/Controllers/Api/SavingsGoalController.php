<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\SavingsGoal;
use Illuminate\Http\Request;

class SavingsGoalController extends Controller
{
    public function index(Request $request)
    {
        return response()->json(SavingsGoal::where('user_id', $request->user()->id)->orderByDesc('created_at')->get());
    }

    public function store(Request $request)
    {
        $data = $request->validate([
            'title' => 'required|string|max:255',
            'target_amount' => 'required|integer|min:1', // BDT
            'saved_amount' => 'nullable|integer|min:0',
            'target_date' => 'nullable|date',
            'status' => 'nullable|in:active,completed,paused,cancelled',
        ]);

        $goal = SavingsGoal::create([
            'user_id' => $request->user()->id,
            'title' => $data['title'],
            'target_amount_paisa' => $data['target_amount'] * 100,
            'saved_amount_paisa' => ($data['saved_amount'] ?? 0) * 100,
            'target_date' => $data['target_date'] ?? null,
            'status' => $data['status'] ?? 'active',
        ]);

        return response()->json($goal, 201);
    }

    public function update(Request $request, SavingsGoal $savingsGoal)
    {
        $this->ensureOwner($request, $savingsGoal);
        $data = $request->validate([
            'title' => 'required|string|max:255',
            'target_amount' => 'required|integer|min:1',
            'saved_amount' => 'nullable|integer|min:0',
            'target_date' => 'nullable|date',
            'status' => 'nullable|in:active,completed,paused,cancelled',
        ]);

        $savingsGoal->update([
            'title' => $data['title'],
            'target_amount_paisa' => $data['target_amount'] * 100,
            'saved_amount_paisa' => ($data['saved_amount'] ?? 0) * 100,
            'target_date' => $data['target_date'] ?? null,
            'status' => $data['status'] ?? $savingsGoal->status,
        ]);

        return response()->json($savingsGoal);
    }

    public function destroy(Request $request, SavingsGoal $savingsGoal)
    {
        $this->ensureOwner($request, $savingsGoal);
        $savingsGoal->delete();
        return response()->json(['message' => 'Deleted']);
    }

    private function ensureOwner(Request $request, SavingsGoal $goal): void
    {
        if ((int) $goal->user_id !== (int) $request->user()->id) {
            abort(403, 'Forbidden');
        }
    }
}
