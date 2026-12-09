<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class FinancialProfile extends Model
{
    protected $fillable = [
        'user_id',
        'name',
        'monthly_salary',
        'monthly_salary_paisa',
        'fixed_expenses',
        'fixed_expenses_paisa',
        'savings_goal',
        'savings_goal_paisa',
        'language',
        'timezone',
        'daily_reminder_enabled',
        'reminder_hour',
        'reminder_minute',
    ];

    protected $casts = [
        'daily_reminder_enabled' => 'boolean',
    ];

    protected static function booted(): void
    {
        static::saving(function (FinancialProfile $profile) {
            // Keep BDT fields and paisa fields in sync (BDT fields are API source of truth).
            $profile->monthly_salary_paisa = ((int) $profile->monthly_salary) * 100;
            $profile->fixed_expenses_paisa = ((int) $profile->fixed_expenses) * 100;
            $profile->savings_goal_paisa = ((int) $profile->savings_goal) * 100;
        });
    }
}
