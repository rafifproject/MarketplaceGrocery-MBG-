<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class EnsureRole
{
    public function handle(Request $request, Closure $next, string ...$roles): Response
    {
        $user = $request->user();

        if (! $user || ! in_array($user->role, $roles, true)) {
            if ($request->is('api/*') || $request->expectsJson()) {
                return response()->json([
                    'message' => 'Akses ditolak. Role tidak sesuai.',
                ], 403);
            }

            abort(403, 'Akses ditolak.');
        }

        if (! $user->is_active) {
            if ($request->is('api/*') || $request->expectsJson()) {
                return response()->json([
                    'message' => 'Akun Anda sedang dinonaktifkan oleh admin.',
                ], 403);
            }

            abort(403, 'Akun dinonaktifkan.');
        }

        return $next($request);
    }
}
