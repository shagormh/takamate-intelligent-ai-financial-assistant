<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class AiChatMessage extends Model
{
    protected $fillable = ['user_id', 'conversation_id', 'role', 'content', 'suggestions'];

    protected $casts = ['suggestions' => 'array'];
}
