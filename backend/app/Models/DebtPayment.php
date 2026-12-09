<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class DebtPayment extends Model
{
    protected $fillable = ['user_id', 'debt_id', 'amount_paisa', 'paid_at', 'note'];

    protected $casts = ['paid_at' => 'datetime'];
}
