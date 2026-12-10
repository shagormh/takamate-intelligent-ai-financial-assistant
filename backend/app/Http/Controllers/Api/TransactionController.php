<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Transaction;
use Illuminate\Http\Request;

class TransactionController extends Controller
{
    public function index(Request $request)
    {
        $query = Transaction::where('user_id', $request->user()->id)->orderByDesc('occurred_at');

        if ($request->filled('date')) {
            $query->whereDate('occurred_at', $request->date);
        }
        if ($request->filled('category')) {
            $query->where('category', $request->category);
        }

        return response()->json($query->get());
    }

    public function store(Request $request)
    {
        $data = $request->validate([
            'title' => 'required|string|max:255',
            'category' => 'required|string|max:100',
            'amount' => 'required|integer|min:1',
            'type' => 'nullable|in:expense,income',
            'note' => 'nullable|string|max:255',
            'source' => 'nullable|string|max:50',
            'occurred_at' => 'required|date',
        ]);
        $data['source'] = $data['source'] ?? 'manual';
        $data['type'] = $data['type'] ?? 'expense';
        $data['user_id'] = $request->user()->id;

        $transaction = Transaction::create($data);
        return response()->json($transaction, 201);
    }

    public function show(Request $request, Transaction $transaction)
    {
        $this->ensureOwner($request, $transaction);
        return response()->json($transaction);
    }

    public function update(Request $request, Transaction $transaction)
    {
        $this->ensureOwner($request, $transaction);
        $data = $request->validate([
            'title' => 'required|string|max:255',
            'category' => 'required|string|max:100',
            'amount' => 'required|integer|min:1',
            'type' => 'nullable|in:expense,income',
            'note' => 'nullable|string|max:255',
            'source' => 'nullable|string|max:50',
            'occurred_at' => 'required|date',
        ]);

        $transaction->update($data);
        return response()->json($transaction);
    }

    public function destroy(Request $request, Transaction $transaction)
    {
        $this->ensureOwner($request, $transaction);
        $transaction->delete();
        return response()->json(['message' => 'Deleted']);
    }

    private function ensureOwner(Request $request, Transaction $transaction): void
    {
        if ((int) $transaction->user_id !== (int) $request->user()->id) {
            abort(403, 'Forbidden');
        }
    }
}
