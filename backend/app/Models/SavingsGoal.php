<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class SavingsGoal extends Model
{
    protected $fillable = [
        'user_id', 'title', 'target_amount_paisa', 'saved_amount_paisa', 'target_date', 'status',
    ];

    protected $casts = ['target_date' => 'date'];
}
