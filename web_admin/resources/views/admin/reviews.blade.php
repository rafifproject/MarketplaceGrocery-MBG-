@extends('admin.layout')
@section('title', 'Ulasan & Rating')

@section('content')
<div class="rounded-3xl bg-[#FFFFFF] dark:bg-[#0F172A]/75 glass-card border border-[#E2E8F0] dark:border-slate-400/15 shadow-sm overflow-hidden">
    <div class="overflow-x-auto">
        <table class="w-full text-sm text-left">
            <thead class="bg-[#F8FAFC] dark:bg-[#040C1E]/60 text-xs uppercase tracking-wider text-[#64748B] dark:text-[#94A3B8]">
                <tr>
                    <th class="px-4 py-3.5 w-12">No</th>
                    <th class="px-6 py-3.5">Pembeli</th>
                    <th class="px-6 py-3.5">Toko</th>
                    <th class="px-6 py-3.5">Produk</th>
                    <th class="px-6 py-3.5">Bintang</th>
                    <th class="px-6 py-3.5">Komentar</th>
                    <th class="px-6 py-3.5">Balasan Penjual</th>
                    <th class="px-6 py-3.5">Aksi</th>
                </tr>
            </thead>
            <tbody class="divide-y divide-[#E2E8F0] dark:divide-slate-400/15">
                @forelse($reviews as $rev)
                    <tr class="hover:bg-slate-50/70 dark:hover:bg-slate-800/30 transition">
                        <td class="px-4 py-3.5 font-mono text-xs text-[#64748B]">{{ $reviews->firstItem() + $loop->index }}</td>
                        <td class="px-6 py-3.5 font-semibold">{{ $rev->buyer?->name ?? '-' }}</td>
                        <td class="px-6 py-3.5 text-xs text-[#334155] dark:text-[#CBD5E1]">{{ $rev->product?->store?->name ?? '-' }}</td>
                        <td class="px-6 py-3.5 font-medium">{{ $rev->product?->name ?? '-' }}</td>
                        <td class="px-6 py-3.5 font-mono text-xs font-bold text-[#F59E0B]">★ {{ $rev->rating }}.0</td>
                        <td class="px-6 py-3.5 text-xs text-[#334155] dark:text-[#CBD5E1]">{{ $rev->comment ?: '-' }}</td>
                        <td class="px-6 py-3.5 text-xs text-[#10B981]">{{ $rev->seller_reply ?: '-' }}</td>
                        <td class="px-6 py-3.5">
                            <form method="POST" action="{{ route('admin.reviews.delete', $rev->id) }}" onsubmit="return confirm('Hapus ulasan ini?')">
                                @csrf
                                @method('DELETE')
                                <button class="px-3.5 py-1 text-xs font-semibold rounded-full border border-[#EF4444]/30 text-[#EF4444] hover:bg-[#EF4444] hover:text-white transition duration-300">
                                    Hapus
                                </button>
                            </form>
                        </td>
                    </tr>
                @empty
                    <tr><td colspan="8" class="px-6 py-8 text-center text-[#64748B] dark:text-[#94A3B8]">Belum ada ulasan dari pembeli.</td></tr>
                @endforelse
            </tbody>
        </table>
    </div>
</div>
<div class="mt-4">{{ $reviews->links() }}</div>
@endsection
