<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\FinancialProfile;
use Illuminate\Http\Request;

class ProfileController extends Controller
{
    public function show(Request $request)
    {
        $profile = FinancialProfile::where('user_id', $request->user()->id)->first();
        return response()->json($profile); // null if not set yet
    }

    public function update(Request $request)
    {
        $profile = FinancialProfile::firstOrNew(['user_id' => $request->user()->id]);
        $data = $request->validate([
            'name' => 'required|string|max:255',
            'monthly_salary' => 'required|integer|min:1',
            'fixed_expenses' => 'required|integer|min:0',
            'savings_goal' => 'required|integer|min:0',
            'language' => 'nullable|string|max:50',
            'daily_reminder_enabled' => 'boolean',
            'reminder_hour' => 'integer|min:0|max:23',
            'reminder_minute' => 'integer|min:0|max:59',
        ]);

        if (($data['fixed_expenses'] + $data['savings_goal']) >= $data['monthly_salary']) {
            return response()->json(['message' => 'Income must be greater than fixed expenses + savings goal.'], 422);
        }

        $profile->fill($data);
        $profile->user_id = $request->user()->id;
        $profile->save();
        return response()->json($profile);
    }
}
