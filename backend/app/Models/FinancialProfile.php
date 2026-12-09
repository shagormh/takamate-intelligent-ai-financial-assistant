<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class FinancialProfile extends Model
{
    protected $fillable = [
        'user_id',
        'name',
        'monthly_salary',
        'fixed_expenses',
        'savings_goal',
        'language',
        'daily_reminder_enabled',
        'reminder_hour',
        'reminder_minute',
    ];

    protected $casts = [
        'daily_reminder_enabled' => 'boolean',
    ];
}
