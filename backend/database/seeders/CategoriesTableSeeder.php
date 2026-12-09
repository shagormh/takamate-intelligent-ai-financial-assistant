<?php

namespace Database\Seeders;

use App\Models\Category;
use Illuminate\Database\Seeder;
use Illuminate\Support\Str;

class CategoriesTableSeeder extends Seeder
{
    public function run(): void
    {
        $expense = ['Food', 'Transport', 'Shopping', 'Bills', 'Other'];
        $income = ['Salary', 'Freelance', 'Business', 'Other income'];

        foreach ($expense as $name) {
            Category::firstOrCreate(
                ['user_id' => null, 'slug' => Str::slug($name), 'type' => 'expense'],
                ['name' => $name]
            );
        }

        foreach ($income as $name) {
            Category::firstOrCreate(
                ['user_id' => null, 'slug' => Str::slug($name), 'type' => 'income'],
                ['name' => $name]
            );
        }
    }
}
