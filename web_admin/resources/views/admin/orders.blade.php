@extends('admin.layout')
@section('title', 'Kelola Pesanan')

@section('content')
<div class="mb-5 flex flex-wrap gap-2 text-xs font-semibold">
    @foreach([
        null => 'Semua',
        'belum_bayar' => 'Belum Bayar',
        'belum_diproses' => 'Belum Diproses',
        'dikemas' => 'Dikemas',
        'dikirim' => 'Dikirim',
        'selesai' => 'Selesai',
        'dibatalkan' => 'Dibatalkan',
    ] as $statusVal => $label)
        @php $isActive = request('status') === $statusVal; @endphp
        <a href="{{ route('admin.orders', $statusVal ? ['status' => $statusVal] : []) }}"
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
                    <th class="px-6 py-3.5">Kode Order</th>
                    <th class="px-6 py-3.5">Pembeli</th>
                    <th class="px-6 py-3.5">Toko</th>
                    <th class="px-6 py-3.5">Metode</th>
                    <th class="px-6 py-3.5">Total</th>
                    <th class="px-6 py-3.5">Status</th>
                    <th class="px-6 py-3.5">Aksi</th>
                </tr>
            </thead>
            <tbody class="divide-y divide-[#E2E8F0] dark:divide-slate-400/15">
                @forelse($orders as $order)
                    <tr class="hover:bg-slate-50/70 dark:hover:bg-slate-800/30 transition">
                        <td class="px-4 py-3.5 font-mono text-xs text-[#64748B]">{{ $orders->firstItem() + $loop->index }}</td>
                        <td class="px-6 py-3.5 font-mono text-xs font-semibold text-[#0070F3] dark:text-[#00C2FF]">{{ $order->order_code }}</td>
                        <td class="px-6 py-3.5">{{ $order->buyer?->name ?? '-' }}</td>
                        <td class="px-6 py-3.5 text-[#334155] dark:text-[#CBD5E1]">{{ $order->store?->name ?? '-' }}</td>
                        <td class="px-6 py-3.5 uppercase text-xs font-mono">{{ $order->payment_method }} ({{ $order->payment_status }})</td>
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
                        <td class="px-6 py-3.5">
                            <form method="POST" action="{{ route('admin.orders.delete', $order->id) }}" onsubmit="return confirm('Hapus pesanan ini?')">
                                @csrf
                                @method('DELETE')
                                <button class="px-3.5 py-1 text-xs font-semibold rounded-full border border-[#EF4444]/30 text-[#EF4444] hover:bg-[#EF4444] hover:text-white transition duration-300">
                                    Hapus
                                </button>
                            </form>
                        </td>
                    </tr>
                @empty
                    <tr><td colspan="6" class="px-6 py-8 text-center text-[#64748B] dark:text-[#94A3B8]">Belum ada pesanan.</td></tr>
                @endforelse
            </tbody>
        </table>
    </div>
</div>
<div class="mt-4">{{ $orders->links() }}</div>
@endsection
