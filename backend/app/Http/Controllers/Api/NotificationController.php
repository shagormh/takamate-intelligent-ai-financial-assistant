<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AppNotification;
use Illuminate\Http\Request;

class NotificationController extends Controller
{
    public function index(Request $request)
    {
        return response()->json(
            AppNotification::where('user_id', $request->user()->id)->orderByDesc('created_at')->limit(50)->get()
        );
    }

    public function markRead(Request $request, AppNotification $notification)
    {
        if ((int) $notification->user_id !== (int) $request->user()->id) {
            abort(403, 'Forbidden');
        }
        $notification->update(['read_at' => now()]);
        return response()->json($notification);
    }
}
