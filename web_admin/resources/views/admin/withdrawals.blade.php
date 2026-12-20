@extends('admin.layout')
@section('title', 'Penarikan Dana Seller')

@section('content')
<div class="rounded-3xl bg-[#FFFFFF] dark:bg-[#0F172A]/75 glass-card border border-[#E2E8F0] dark:border-slate-400/15 shadow-sm overflow-hidden">
    <div class="overflow-x-auto">
        <table class="w-full text-sm text-left">
            <thead class="bg-[#F8FAFC] dark:bg-[#040C1E]/60 text-xs uppercase tracking-wider text-[#64748B] dark:text-[#94A3B8]">
                <tr>
                    <th class="px-4 py-3.5 w-12">No</th>
                    <th class="px-6 py-3.5">Toko</th>
                    <th class="px-6 py-3.5">Bank / E-Wallet</th>
                    <th class="px-6 py-3.5">No. Rekening / Akun</th>
                    <th class="px-6 py-3.5">Nominal</th>
                    <th class="px-6 py-3.5">Status</th>
                    <th class="px-6 py-3.5">Aksi</th>
                </tr>
            </thead>
            <tbody class="divide-y divide-[#E2E8F0] dark:divide-slate-400/15">
                @forelse($withdrawals as $wd)
                    <tr class="hover:bg-slate-50/70 dark:hover:bg-slate-800/30 transition">
                        <td class="px-4 py-3.5 font-mono text-xs text-[#64748B]">{{ $withdrawals->firstItem() + $loop->index }}</td>
                        <td class="px-6 py-3.5 font-semibold">{{ $wd->store?->name ?? '-' }}</td>
                        <td class="px-6 py-3.5 text-xs font-semibold">
                            {{ $wd->bankAccount?->bank_name ?? '-' }}
                        </td>
                        <td class="px-6 py-3.5 text-xs">
                            @if($wd->bankAccount)
                                <span class="font-mono">{{ $wd->bankAccount->account_number }}</span>
                                <span class="text-[#64748B]">({{ $wd->bankAccount->account_holder }})</span>
                            @else
                                -
                            @endif
                        </td>
                        <td class="px-6 py-3.5 font-mono font-semibold">Rp {{ number_format($wd->amount, 0, ',', '.') }}</td>
                        <td class="px-6 py-3.5">
                            @php
                                $wdBadge = match($wd->status) {
                                    'approved' => 'bg-[#10B981]/15 text-[#10B981]',
                                    'rejected' => 'bg-[#EF4444]/15 text-[#EF4444]',
                                    default => 'bg-[#F59E0B]/15 text-[#F59E0B]',
                                };
                            @endphp
                            <span class="px-3 py-1 text-xs font-semibold rounded-full {{ $wdBadge }}">{{ $wd->status }}</span>
                        </td>
                        <td class="px-6 py-3.5">
                            @if($wd->status === 'pending')
                                <div class="flex gap-2">
                                    <form method="POST" action="{{ route('admin.withdrawals.process', $wd->id) }}">
                                        @csrf
                                        <input type="hidden" name="action" value="approved">
                                        <button class="px-3.5 py-1 text-xs font-semibold rounded-full bg-[#10B981] text-white hover:opacity-90 transition duration-300">Approve</button>
                                    </form>
                                    <form method="POST" action="{{ route('admin.withdrawals.process', $wd->id) }}">
                                        @csrf
                                        <input type="hidden" name="action" value="rejected">
                                        <button class="px-3.5 py-1 text-xs font-semibold rounded-full border border-[#EF4444]/30 text-[#EF4444] hover:bg-[#EF4444] hover:text-white transition duration-300">Tolak</button>
                                    </form>
                                </div>
                            @else
                                <span class="text-xs text-[#64748B] dark:text-[#94A3B8]">Diproses</span>
                            @endif
                        </td>
                    </tr>
                @empty
                    <tr><td colspan="5" class="px-6 py-8 text-center text-[#64748B] dark:text-[#94A3B8]">Belum ada pengajuan penarikan dana.</td></tr>
                @endforelse
            </tbody>
        </table>
    </div>
</div>
<div class="mt-4">{{ $withdrawals->links() }}</div>
@endsection
