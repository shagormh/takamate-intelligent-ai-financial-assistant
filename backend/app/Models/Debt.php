<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Debt extends Model
{
    protected $fillable = [
        'user_id', 'person_name', 'direction', 'principal_paisa', 'remaining_paisa', 'due_date', 'status', 'note',
    ];

    protected $casts = ['due_date' => 'date'];

    public function payments()
    {
        return $this->hasMany(DebtPayment::class)->orderByDesc('paid_at');
    }
}
