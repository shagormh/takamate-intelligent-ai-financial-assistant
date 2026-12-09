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

        $spentToday = (int) $todayTransactions->sum('amount');
        $monthlySalary = $profile->monthly_salary ?? 20000;
        $fixedExpenses = $profile->fixed_expenses ?? 6000;
        $savingsGoal = $profile->savings_goal ?? 5000;
        $variableBudget = $monthlySalary - $fixedExpenses - $savingsGoal;

        // Simple MVP: day 1 / 30-day month assumptions (can be dynamic later)
        $dayOfMonth = 1;
        $daysInMonth = 30;
        $spentBeforeToday = 0;
        $daysLeftIncludingToday = $daysInMonth - $dayOfMonth + 1;
        $remainingAfterToday = $variableBudget - $spentBeforeToday - $spentToday;
        $todayBaseLimit = (int) ceil(($variableBudget - $spentBeforeToday) / $daysLeftIncludingToday);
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
