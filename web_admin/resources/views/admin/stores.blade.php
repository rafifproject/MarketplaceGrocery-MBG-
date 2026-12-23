@extends('admin.layout')
@section('title', 'Kelola Toko Penjual')

@section('content')
<div class="rounded-3xl bg-[#FFFFFF] dark:bg-[#0F172A]/75 glass-card border border-[#E2E8F0] dark:border-slate-400/15 shadow-sm overflow-hidden">
    <div class="overflow-x-auto">
        <table class="w-full text-sm text-left">
            <thead class="bg-[#F8FAFC] dark:bg-[#040C1E]/60 text-xs uppercase tracking-wider text-[#64748B] dark:text-[#94A3B8]">
                <tr>
                    <th class="px-4 py-3.5 w-12">No</th>
                    <th class="px-6 py-3.5">Nama Toko</th>
                    <th class="px-6 py-3.5">Pemilik</th>
                    <th class="px-6 py-3.5">No. HP</th>
                    <th class="px-6 py-3.5">Kata Sandi</th>
                    <th class="px-6 py-3.5">PIN</th>
                    <th class="px-6 py-3.5">Rating Toko</th>
                    <th class="px-6 py-3.5">Login Via</th>
                    <th class="px-6 py-3.5">Operasional</th>
                    <th class="px-6 py-3.5">Verifikasi</th>
                    <th class="px-6 py-3.5">Aksi</th>
                </tr>
            </thead>
            <tbody class="divide-y divide-[#E2DACD] dark:divide-slate-400/15">
                @forelse($stores as $store)
                    <tr class="hover:bg-slate-50/70 dark:hover:bg-slate-800/30 transition">
                        <td class="px-4 py-3.5 font-mono text-xs text-[#64748B]">{{ $stores->firstItem() + $loop->index }}</td>
                        <td class="px-6 py-3.5 font-semibold">{{ $store->name }}</td>
                        <td class="px-6 py-3.5 text-[#334155] dark:text-[#CBD5E1]">{{ $store->owner?->name }} <span class="font-mono text-xs text-[#64748B]">({{ $store->owner?->email }})</span></td>
                        <td class="px-6 py-3.5 font-mono text-xs text-[#334155] dark:text-[#CBD5E1]">{{ $store->phone ?? $store->owner?->phone ?? '-' }}</td>
                        <td class="px-6 py-3.5 font-mono text-xs font-semibold text-[#0F382B] dark:text-[#00C2FF]">password</td>
                        <td class="px-6 py-3.5 font-mono text-xs font-semibold text-[#0F382B] dark:text-[#00C2FF]">{{ $store->owner?->plain_pin ?: ($store->owner?->transaction_pin ? '•••••• (Aktif)' : '-') }}</td>
                        <td class="px-6 py-3.5 font-mono text-xs font-bold text-[#F59E0B]">★ {{ number_format($store->products_avg_rating ?? 0, 1) }}</td>
                        <td class="px-6 py-3.5">
                            <span class="px-3 py-1 text-xs font-semibold rounded-full {{ $store->owner?->google_id ? 'bg-[#00C2FF]/15 text-[#0070F3] dark:text-[#00C2FF]' : 'bg-[#F4EFE6] dark:bg-slate-800 text-[#26201B] dark:text-slate-200 border border-[#E2DACD] dark:border-slate-700' }}">
                                {{ $store->owner?->google_id ? 'Google' : 'Email' }}
                            </span>
                        </td>
                        <td class="px-6 py-3.5">
                            <span class="px-3 py-1 text-xs font-semibold rounded-full {{ $store->is_open ? 'bg-[#00C2FF]/15 text-[#0070F3] dark:text-[#00C2FF]' : 'bg-slate-200/60 dark:bg-slate-700 text-[#64748B]' }}">
                                {{ $store->is_open ? 'Buka' : 'Tutup' }}
                            </span>
                        </td>
                        <td class="px-6 py-3.5">
                            <span class="px-3 py-1 text-xs font-semibold rounded-full {{ $store->is_verified ? 'bg-[#10B981]/15 text-[#10B981]' : 'bg-[#F59E0B]/15 text-[#F59E0B]' }}">
                                {{ $store->is_verified ? 'Verified' : 'Belum' }}
                            </span>
                        </td>
                        <td class="px-6 py-3.5">
                            <form method="POST" action="{{ route('admin.stores.verify', $store->id) }}">
                                @csrf
                                <button class="px-3.5 py-1 text-xs font-semibold rounded-full border border-[#E2E8F0] dark:border-slate-400/25 hover:border-[#00C2FF] transition duration-300">
                                    {{ $store->is_verified ? 'Cabut Verifikasi' : 'Verifikasi' }}
                                </button>
                            </form>
                        </td>
                    </tr>
                @empty
                    <tr><td colspan="5" class="px-6 py-8 text-center text-[#64748B] dark:text-[#94A3B8]">Belum ada toko.</td></tr>
                @endforelse
            </tbody>
        </table>
    </div>
</div>
<div class="mt-4">{{ $stores->links() }}</div>
@endsection
