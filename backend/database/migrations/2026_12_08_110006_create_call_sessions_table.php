<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('call_sessions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('provider', 50)->nullable();
            $table->string('provider_call_id', 100)->nullable()->unique();
            $table->dateTime('scheduled_for')->nullable();
            $table->dateTime('started_at')->nullable();
            $table->dateTime('ended_at')->nullable();
            $table->enum('status', ['scheduled','in_progress','completed','missed','failed','cancelled'])->default('scheduled');
            $table->text('summary_text')->nullable();
            $table->text('error_message')->nullable();
            $table->timestamps();
            $table->index(['user_id', 'scheduled_for']);
            $table->index(['status', 'scheduled_for']);
        });
    }
    public function down(): void { Schema::dropIfExists('call_sessions'); }
};
