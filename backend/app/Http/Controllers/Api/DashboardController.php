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
        $date = $request->input('date', Carbon::today('Asia/Dhaka')->toDateString());
        $profile = FinancialProfile::where('user_id', $userId)->first();

        // occurred_at is stored in UTC; $date is a local (app timezone) date.
        $dateObj = Carbon::parse($date, 'Asia/Dhaka');
        $dayStartUtc = $dateObj->copy()->startOfDay()->utc()->toDateTimeString();
        $dayEndUtc = $dateObj->copy()->endOfDay()->utc()->toDateTimeString();
        $monthStartUtc = $dateObj->copy()->startOfMonth()->utc()->toDateTimeString();

        $todayTransactions = Transaction::where('user_id', $userId)
            ->whereBetween('occurred_at', [$dayStartUtc, $dayEndUtc])
            ->orderByDesc('occurred_at')
            ->get();

        $spentToday = (int) $todayTransactions->where('type', 'expense')->sum('amount');
        $monthlySalary = $profile->monthly_salary ?? 0;
        $fixedExpenses = $profile->fixed_expenses ?? 0;
        $savingsGoal = $profile->savings_goal ?? 0;
        $variableBudget = max(0, $monthlySalary - $fixedExpenses - $savingsGoal);

        // Dynamic month context from the requested date (no fixed assumptions).
        $dayOfMonth = $dateObj->day;
        $daysInMonth = $dateObj->daysInMonth;
        $spentBeforeToday = (int) Transaction::where('user_id', $userId)->where('type', 'expense')
            ->where('occurred_at', '>=', $monthStartUtc)
            ->where('occurred_at', '<', $dayStartUtc)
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
