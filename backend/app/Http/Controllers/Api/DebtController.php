<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Debt;
use App\Models\DebtPayment;
use Illuminate\Http\Request;

class DebtController extends Controller
{
    public function index(Request $request)
    {
        return response()->json(
            Debt::where('user_id', $request->user()->id)->with('payments')->orderByDesc('created_at')->get()
        );
    }

    public function store(Request $request)
    {
        $data = $request->validate([
            'person_name' => 'required|string|max:255',
            'direction' => 'required|in:lent,borrowed',
            'principal_amount' => 'required|integer|min:1', // BDT
            'due_date' => 'nullable|date',
            'note' => 'nullable|string|max:1000',
        ]);

        $paisa = $data['principal_amount'] * 100;
        $debt = Debt::create([
            'user_id' => $request->user()->id,
            'person_name' => $data['person_name'],
            'direction' => $data['direction'],
            'principal_paisa' => $paisa,
            'remaining_paisa' => $paisa,
            'due_date' => $data['due_date'] ?? null,
            'status' => 'open',
            'note' => $data['note'] ?? null,
        ]);

        return response()->json($debt->load('payments'), 201);
    }

    public function update(Request $request, Debt $debt)
    {
        $this->ensureOwner($request, $debt);
        $data = $request->validate([
            'person_name' => 'required|string|max:255',
            'direction' => 'required|in:lent,borrowed',
            'principal_amount' => 'required|integer|min:1',
            'due_date' => 'nullable|date',
            'note' => 'nullable|string|max:1000',
            'status' => 'nullable|in:open,settled,overdue',
        ]);

        $debt->update([
            'person_name' => $data['person_name'],
            'direction' => $data['direction'],
            'principal_paisa' => $data['principal_amount'] * 100,
            'remaining_paisa' => min($debt->remaining_paisa, $data['principal_amount'] * 100),
            'due_date' => $data['due_date'] ?? null,
            'note' => $data['note'] ?? null,
            'status' => $data['status'] ?? $debt->status,
        ]);

        return response()->json($debt->load('payments'));
    }

    public function destroy(Request $request, Debt $debt)
    {
        $this->ensureOwner($request, $debt);
        $debt->delete();
        return response()->json(['message' => 'Deleted']);
    }

    public function storePayment(Request $request, Debt $debt)
    {
        $this->ensureOwner($request, $debt);
        $data = $request->validate([
            'amount' => 'required|integer|min:1', // BDT
            'paid_at' => 'nullable|date',
            'note' => 'nullable|string|max:1000',
        ]);

        $paisa = $data['amount'] * 100;
        $payment = DebtPayment::create([
            'user_id' => $request->user()->id,
            'debt_id' => $debt->id,
            'amount_paisa' => $paisa,
            'paid_at' => $data['paid_at'] ?? now(),
            'note' => $data['note'] ?? null,
        ]);

        $debt->remaining_paisa = max(0, $debt->remaining_paisa - $paisa);
        $debt->status = $debt->remaining_paisa === 0 ? 'settled' : $debt->status;
        $debt->save();

        return response()->json(['payment' => $payment, 'debt' => $debt->fresh()->load('payments')], 201);
    }

    private function ensureOwner(Request $request, Debt $debt): void
    {
        if ((int) $debt->user_id !== (int) $request->user()->id) {
            abort(403, 'Forbidden');
        }
    }
}
