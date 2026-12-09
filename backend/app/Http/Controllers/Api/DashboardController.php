<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\FinancialProfile;
use App\Models\Transaction;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;

class DashboardController extends Controller
{
    public function summary(Request $request)
    {
        $userId = $request->user()->id;
        $date = $request->input('date', Carbon::today()->toDateString());
        $profile = FinancialProfile::where('user_id', $userId)->first();

        $todayTransactions = Transaction::where('user_id', $userId)
            ->whereDate('occurred_at', $date)
            ->orderByDesc('occurred_at')
            ->get();

        $spentToday = (int) $todayTransactions->where('type', 'expense')->sum('amount');
        $monthlySalary = $profile->monthly_salary ?? 0;
        $fixedExpenses = $profile->fixed_expenses ?? 0;
        $savingsGoal = $profile->savings_goal ?? 0;
        $variableBudget = max(0, $monthlySalary - $fixedExpenses - $savingsGoal);

        // Dynamic month context from the requested date (no fixed assumptions).
        $dateObj = Carbon::parse($date);
        $dayOfMonth = $dateObj->day;
        $daysInMonth = $dateObj->daysInMonth;
        $spentBeforeToday = (int) Transaction::where('user_id', $userId)->where('type', 'expense')
            ->whereYear('occurred_at', $dateObj->year)
            ->whereMonth('occurred_at', $dateObj->month)
            ->whereDate('occurred_at', '<', $date)
            ->sum('amount');
        $daysLeftIncludingToday = max(1, $daysInMonth - $dayOfMonth + 1);
        $remainingAfterToday = $variableBudget - $spentBeforeToday - $spentToday;
        $todayBaseLimit = max(0, (int) ceil(($variableBudget - $spentBeforeToday) / $daysLeftIncludingToday));
        $overspent = max(0, $spentToday - $todayBaseLimit);
        $tomorrowRecoverTarget = max(0, $todayBaseLimit - $overspent);

        return response()->json([
            'profile' => $profile,
            'date' => $date,
            'today_base_limit' => $todayBaseLimit,
            'spent_today' => $spentToday,
            'remaining_after_today' => $remainingAfterToday,
            'overspent' => $overspent,
            'tomorrow_recover_target' => $tomorrowRecoverTarget,
            'variable_budget' => $variableBudget,
            'today_transactions' => $todayTransactions,
        ]);
    }
}
