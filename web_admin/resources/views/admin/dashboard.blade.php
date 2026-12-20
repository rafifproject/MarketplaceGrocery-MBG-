@extends('admin.layout')
@section('title', 'Dashboard')

@section('content')
<div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-5 mb-8">
    <div class="p-6 rounded-2xl bg-[#FFFFFF] dark:bg-[#0F172A]/75 glass-card border border-[#E2E8F0] dark:border-slate-400/15 shadow-sm">
        <p class="text-xs font-semibold uppercase tracking-wider text-[#64748B] dark:text-[#94A3B8]">Total Pembeli</p>
        <p class="text-3xl font-display font-extrabold tracking-tight mt-2 text-[#0F172A] dark:text-white">{{ $stats['buyers'] }}</p>
        <span class="inline-block mt-3 px-2.5 py-0.5 text-[11px] font-semibold rounded-full bg-[#00C2FF]/15 text-[#0070F3] dark:text-[#00C2FF]">Aktif</span>
    </div>
    <div class="p-6 rounded-2xl bg-[#FFFFFF] dark:bg-[#0F172A]/75 glass-card border border-[#E2E8F0] dark:border-slate-400/15 shadow-sm">
        <p class="text-xs font-semibold uppercase tracking-wider text-[#64748B] dark:text-[#94A3B8]">Total Toko / Penjual</p>
        <p class="text-3xl font-display font-extrabold tracking-tight mt-2 text-[#0F172A] dark:text-white">{{ $stats['stores'] }}</p>
        <span class="inline-block mt-3 px-2.5 py-0.5 text-[11px] font-semibold rounded-full bg-[#38BDF8]/15 text-[#0070F3] dark:text-[#38BDF8]">Terdaftar</span>
    </div>
    <div class="p-6 rounded-2xl bg-[#FFFFFF] dark:bg-[#0F172A]/75 glass-card border border-[#E2E8F0] dark:border-slate-400/15 shadow-sm">
        <p class="text-xs font-semibold uppercase tracking-wider text-[#64748B] dark:text-[#94A3B8]">Total Produk</p>
        <p class="text-3xl font-display font-extrabold tracking-tight mt-2 text-[#0F172A] dark:text-white">{{ $stats['products'] }}</p>
        <span class="inline-block mt-3 px-2.5 py-0.5 text-[11px] font-semibold rounded-full bg-[#F59E0B]/15 text-[#F59E0B]">Katalog</span>
    </div>
    <div class="p-6 rounded-2xl bg-[#FFFFFF] dark:bg-[#0F172A]/75 glass-card border border-[#E2E8F0] dark:border-slate-400/15 shadow-sm">
        <p class="text-xs font-semibold uppercase tracking-wider text-[#64748B] dark:text-[#94A3B8]">Omzet Selesai</p>
        <p class="text-2xl font-mono font-semibold mt-2 text-[#10B981]">Rp {{ number_format($stats['revenue'], 0, ',', '.') }}</p>
        <span class="inline-block mt-3 px-2.5 py-0.5 text-[11px] font-semibold rounded-full bg-[#10B981]/15 text-[#10B981]">Verified</span>
    </div>
</div>

<div class="rounded-3xl bg-[#FFFFFF] dark:bg-[#0F172A]/75 glass-card border border-[#E2E8F0] dark:border-slate-400/15 shadow-sm overflow-hidden">
    <div class="px-6 py-4 border-b border-[#E2E8F0] dark:border-slate-400/15 flex flex-wrap items-center justify-between gap-3">
        <h3 class="font-display font-bold text-lg text-[#0F172A] dark:text-white">Pesanan Terbaru</h3>
        <span class="px-3.5 py-1 text-xs font-semibold rounded-full bg-[#F59E0B]/15 text-[#F59E0B]">
            Penarikan Pending: {{ $stats['pending_withdrawals'] }}
        </span>
    </div>
    <div class="overflow-x-auto">
        <table class="w-full text-sm text-left">
            <thead class="bg-[#F8FAFC] dark:bg-[#040C1E]/60 text-xs uppercase tracking-wider text-[#64748B] dark:text-[#94A3B8]">
                <tr>
                    <th class="px-6 py-3.5">Kode</th>
                    <th class="px-6 py-3.5">Pembeli</th>
                    <th class="px-6 py-3.5">Toko</th>
                    <th class="px-6 py-3.5">Total</th>
                    <th class="px-6 py-3.5">Status</th>
                </tr>
            </thead>
            <tbody class="divide-y divide-[#E2E8F0] dark:divide-slate-400/15">
                @forelse($recentOrders as $order)
                    <tr class="hover:bg-slate-50/70 dark:hover:bg-slate-800/30 transition">
                        <td class="px-6 py-3.5 font-mono text-xs font-semibold text-[#0070F3] dark:text-[#00C2FF]">{{ $order->order_code }}</td>
                        <td class="px-6 py-3.5">{{ $order->buyer?->name ?? '-' }}</td>
                        <td class="px-6 py-3.5 text-[#334155] dark:text-[#CBD5E1]">{{ $order->store?->name ?? '-' }}</td>
                        <td class="px-6 py-3.5 font-mono">Rp {{ number_format($order->total_price, 0, ',', '.') }}</td>
                        <td class="px-6 py-3.5">
                            @php
                                $badge = match($order->status) {
                                    'selesai' => 'bg-[#10B981]/15 text-[#10B981]',
                                    'dibatalkan' => 'bg-[#EF4444]/15 text-[#EF4444]',
                                    'dikirim', 'dikemas' => 'bg-[#00C2FF]/15 text-[#0070F3] dark:text-[#00C2FF]',
                                    default => 'bg-[#F59E0B]/15 text-[#F59E0B]',
                                };
                            @endphp
                            <span class="px-3 py-1 text-xs font-semibold rounded-full {{ $badge }}">{{ $order->status }}</span>
                        </td>
                    </tr>
                @empty
                    <tr>
                        <td colspan="5" class="px-6 py-8 text-center text-[#64748B] dark:text-[#94A3B8]">Belum ada pesanan.</td>
                    </tr>
                @endforelse
            </tbody>
        </table>
    </div>
</div>
@endsection
