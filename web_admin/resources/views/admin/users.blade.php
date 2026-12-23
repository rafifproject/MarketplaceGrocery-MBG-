@extends('admin.layout')
@section('title', 'Kelola Users')

@section('content')
<div class="mb-5 flex flex-wrap gap-2 text-xs font-semibold">
    @foreach([null => 'Semua', 'pembeli' => 'Pembeli', 'penjual' => 'Penjual', 'admin' => 'Admin'] as $roleVal => $label)
        @php $isActive = request('role') === $roleVal; @endphp
        <a href="{{ route('admin.users', $roleVal ? ['role' => $roleVal] : []) }}"
           class="px-4 py-2 rounded-full transition duration-300 {{ $isActive ? 'bg-gradient-to-r from-[#00C2FF] to-[#0070F3] text-white shadow-sm' : 'bg-[#FFFFFF] dark:bg-[#0F172A]/75 border border-[#E2E8F0] dark:border-slate-400/20 text-[#334155] dark:text-[#CBD5E1] hover:border-[#38BDF8]' }}">
            {{ $label }}
        </a>
    @endforeach
</div>

<div class="rounded-3xl bg-[#FFFFFF] dark:bg-[#0F172A]/75 glass-card border border-[#E2E8F0] dark:border-slate-400/15 shadow-sm overflow-hidden">
    <div class="overflow-x-auto">
        <table class="w-full text-sm text-left">
            <thead class="bg-[#F8FAFC] dark:bg-[#040C1E]/60 text-xs uppercase tracking-wider text-[#64748B] dark:text-[#94A3B8]">
                <tr>
                    <th class="px-4 py-3.5 w-12">No</th>
                    <th class="px-6 py-3.5">Username</th>
                    <th class="px-6 py-3.5">Nama</th>
                    <th class="px-6 py-3.5">Email</th>
                    <th class="px-6 py-3.5">No. HP</th>
                    <th class="px-6 py-3.5">Kata Sandi</th>
                    <th class="px-6 py-3.5">PIN</th>
                    <th class="px-6 py-3.5">Login Via</th>
                    <th class="px-6 py-3.5">Role</th>
                    <th class="px-6 py-3.5">Status</th>
                    <th class="px-6 py-3.5">Aksi</th>
                </tr>
            </thead>
            <tbody class="divide-y divide-[#E2DACD] dark:divide-slate-400/15">
                @foreach($users as $user)
                    <tr class="hover:bg-slate-50/70 dark:hover:bg-slate-800/30 transition">
                        <td class="px-4 py-3.5 font-mono text-xs text-[#64748B]">{{ $users->firstItem() + $loop->index }}</td>
                        <td class="px-6 py-3.5 font-mono text-xs text-[#0070F3] dark:text-[#00C2FF]">{{ $user->username ?? \Illuminate\Support\Str::before($user->email, '@') }}</td>
                        <td class="px-6 py-3.5 font-semibold">{{ $user->name }}</td>
                        <td class="px-6 py-3.5 font-mono text-xs text-[#334155] dark:text-[#CBD5E1]">{{ $user->email }}</td>
                        <td class="px-6 py-3.5 font-mono text-xs text-[#334155] dark:text-[#CBD5E1]">{{ $user->phone ?? '-' }}</td>
                        <td class="px-6 py-3.5 font-mono text-xs font-semibold {{ $user->password ? 'text-[#0F382B] dark:text-[#00C2FF]' : 'text-[#94A3B8]' }}">
                            {{ $user->password ? '•••••• (Aktif)' : 'Belum diatur' }}
                        </td>
                        <td class="px-6 py-3.5 font-mono text-xs font-semibold {{ ($user->plain_pin || $user->transaction_pin) ? 'text-[#0F382B] dark:text-[#00C2FF]' : 'text-[#94A3B8]' }}">
                            {{ $user->plain_pin ?: ($user->transaction_pin ? '•••••• (Aktif)' : 'Belum diatur') }}
                        </td>
                        <td class="px-6 py-3.5">
                            <span class="px-3 py-1 text-xs font-semibold rounded-full {{ $user->google_id ? 'bg-[#00C2FF]/15 text-[#0070F3] dark:text-[#00C2FF]' : 'bg-[#F4EFE6] dark:bg-slate-800 text-[#26201B] dark:text-slate-200 border border-[#E2DACD] dark:border-slate-700' }}">
                                {{ $user->google_id ? 'Google' : 'Email' }}
                            </span>
                        </td>
                        <td class="px-6 py-3.5">
                            <span class="px-3 py-1 text-xs font-semibold rounded-full bg-[#0070F3]/10 text-[#0070F3] dark:text-[#38BDF8]">{{ $user->role }}</span>
                        </td>
                        <td class="px-6 py-3.5">
                            <span class="px-3 py-1 text-xs font-semibold rounded-full {{ $user->is_active ? 'bg-[#10B981]/15 text-[#10B981]' : 'bg-[#EF4444]/15 text-[#EF4444]' }}">
                                {{ $user->is_active ? 'Aktif' : 'Nonaktif' }}
                            </span>
                        </td>
                        <td class="px-6 py-3.5">
                            @if($user->id !== auth()->id())
                                <div class="flex items-center gap-2">
                                    <form method="POST" action="{{ route('admin.users.toggle', $user->id) }}">
                                        @csrf
                                        <button class="px-3.5 py-1 text-xs font-semibold rounded-full border border-[#E2E8F0] dark:border-slate-400/25 hover:border-[#00C2FF] transition duration-300">
                                            {{ $user->is_active ? 'Nonaktifkan' : 'Aktifkan' }}
                                        </button>
                                    </form>
                                    <form method="POST" action="{{ route('admin.users.delete', $user->id) }}" onsubmit="return confirm('Hapus akun ini secara permanen?')">
                                        @csrf
                                        @method('DELETE')
                                        <button class="px-3.5 py-1 text-xs font-semibold rounded-full border border-[#EF4444]/30 text-[#EF4444] hover:bg-[#EF4444] hover:text-white transition duration-300">
                                            Hapus
                                        </button>
                                    </form>
                                </div>
                            @endif
                        </td>
                    </tr>
                @endforeach
            </tbody>
        </table>
    </div>
</div>
<div class="mt-4">{{ $users->links() }}</div>
@endsection
