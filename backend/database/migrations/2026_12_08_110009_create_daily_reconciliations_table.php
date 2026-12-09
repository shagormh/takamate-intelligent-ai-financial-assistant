<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('daily_reconciliations', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('call_session_id')->nullable()->constrained('call_sessions')->nullOnDelete();
            $table->date('reconciliation_date');
            $table->enum('status', ['pending','in_progress','confirmed','updated_after_call','skipped'])->default('pending');
            $table->unsignedBigInteger('recorded_total_paisa')->default(0);
            $table->unsignedBigInteger('confirmed_total_paisa')->default(0);
            $table->unsignedInteger('new_items_count')->default(0);
            $table->unsignedInteger('duplicate_items_count')->default(0);
            $table->timestamp('confirmed_at')->nullable();
            $table->timestamps();
            $table->unique(['user_id', 'reconciliation_date']);
        });
    }
    public function down(): void { Schema::dropIfExists('daily_reconciliations'); }
};
