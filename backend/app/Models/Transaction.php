<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Transaction extends Model
{
    protected $fillable = [
        'user_id',
        'category_id',
        'type',
        'title',
        'category',
        'amount',
        'amount_paisa',
        'note',
        'source',
        'status',
        'occurred_at',
    ];

    protected $casts = [
        'occurred_at' => 'datetime',
    ];

    protected static function booted(): void
    {
        static::saving(function (Transaction $transaction) {
            // Keep BDT amount and paisa amount in sync (amount is source of truth for API).
            $transaction->amount_paisa = ((int) $transaction->amount) * 100;
            if (empty($transaction->type)) {
                $transaction->type = 'expense';
            }
        });
    }
}
