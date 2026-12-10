<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('conversations', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('title', 255)->nullable();
            $table->timestamps();
            $table->index(['user_id', 'updated_at']);
        });

        Schema::table('ai_chat_messages', function (Blueprint $table) {
            $table->foreignId('conversation_id')->nullable()->after('user_id')
                ->constrained('conversations')->cascadeOnDelete();
            $table->index(['conversation_id', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::table('ai_chat_messages', function (Blueprint $table) {
            $table->dropConstrainedForeignId('conversation_id');
        });
        Schema::dropIfExists('conversations');
    }
};
