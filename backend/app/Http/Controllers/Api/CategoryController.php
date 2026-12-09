<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Category;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class CategoryController extends Controller
{
    public function index(Request $request)
    {
        $query = Category::where('is_active', true)
            ->where(fn ($q) => $q->whereNull('user_id')->orWhere('user_id', $request->user()->id));

        if ($request->filled('type')) {
            $query->where('type', $request->type);
        }

        return response()->json($query->orderBy('type')->orderBy('name')->get());
    }

    public function store(Request $request)
    {
        $data = $request->validate([
            'name' => 'required|string|max:100',
            'type' => 'required|in:expense,income',
        ]);

        $category = Category::create([
            'user_id' => $request->user()->id,
            'name' => $data['name'],
            'slug' => Str::slug($data['name']),
            'type' => $data['type'],
        ]);

        return response()->json($category, 201);
    }

    public function destroy(Request $request, Category $category)
    {
        if ((int) $category->user_id !== (int) $request->user()->id) {
            abort(403, 'Forbidden');
        }
        $category->delete();
        return response()->json(['message' => 'Deleted']);
    }
}
