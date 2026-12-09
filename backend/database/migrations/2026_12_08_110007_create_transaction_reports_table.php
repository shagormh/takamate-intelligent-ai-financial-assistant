<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('transaction_reports', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('transaction_id')->nullable()->constrained('transactions')->nullOnDelete();
            $table->foreignId('call_session_id')->nullable()->constrained('call_sessions')->nullOnDelete();
            $table->enum('source', ['manual','voice_app','voice_call']);
            $table->text('raw_text')->nullable();
            $table->string('parsed_title', 255)->nullable();
            $table->unsignedBigInteger('parsed_amount_paisa')->nullable();
            $table->foreignId('parsed_category_id')->nullable()->constrained('categories')->nullOnDelete();
            $table->dateTime('parsed_occurred_at')->nullable();
            $table->decimal('confidence', 5, 2)->nullable();
            $table->enum('status', ['new','matched','needs_review','confirmed','rejected'])->default('new');
            $table->string('source_reference', 100)->nullable();
            $table->timestamps();
            $table->index(['user_id', 'created_at']);
        });
    }
    public function down(): void { Schema::dropIfExists('transaction_reports'); }
};
