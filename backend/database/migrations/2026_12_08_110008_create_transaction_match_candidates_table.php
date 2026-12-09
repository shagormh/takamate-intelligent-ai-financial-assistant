<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('transaction_match_candidates', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('report_id')->constrained('transaction_reports')->cascadeOnDelete();
            $table->foreignId('transaction_id')->constrained('transactions')->cascadeOnDelete();
            $table->decimal('score', 5, 2)->default(0);
            $table->enum('decision', ['auto_linked','needs_review','confirmed_same','confirmed_different'])->default('needs_review');
            $table->enum('decided_by', ['system','ai','user'])->default('system');
            $table->timestamp('decided_at')->nullable();
            $table->timestamps();
            $table->unique(['report_id', 'transaction_id']);
            $table->index(['report_id', 'score']);
        });
    }
    public function down(): void { Schema::dropIfExists('transaction_match_candidates'); }
};
