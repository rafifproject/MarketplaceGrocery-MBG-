@extends('admin.layout')
@section('title', 'Kelola Produk')

@section('content')
<div class="p-4 rounded-2xl bg-[#FCF9F4] dark:bg-[#0F172A]/75 glass-card border border-[#E2DACD] dark:border-slate-400/15 shadow-sm mb-5">
    <form method="GET" action="{{ route('admin.products') }}" class="flex flex-wrap items-center gap-3">
        <select name="store_id" class="px-4 py-2 rounded-full bg-[#F4EFE6] dark:bg-[#121614] border border-[#E2DACD] dark:border-slate-400/20 text-xs font-medium">
            <option value="">Semua Toko</option>
            @foreach($stores as $st)
                <option value="{{ $st->id }}" {{ request('store_id') == $st->id ? 'selected' : '' }}>{{ $st->name }}</option>
            @endforeach
        </select>
        <select name="category_id" class="px-4 py-2 rounded-full bg-[#F4EFE6] dark:bg-[#121614] border border-[#E2DACD] dark:border-slate-400/20 text-xs font-medium">
            <option value="">Semua Kategori</option>
            @foreach($categories as $cat)
                <option value="{{ $cat->id }}" {{ request('category_id') == $cat->id ? 'selected' : '' }}>{{ $cat->name }}</option>
            @endforeach
        </select>
        <button type="submit" class="px-5 py-2 rounded-full bg-[#0F382B] hover:bg-[#164D3B] text-white text-xs font-semibold transition">Filter</button>
        @if(request('store_id') || request('category_id'))
            <a href="{{ route('admin.products') }}" class="px-4 py-2 rounded-full border border-[#E2DACD] dark:border-slate-400/20 text-xs font-semibold">Reset</a>
        @endif
    </form>
</div>

<div class="rounded-3xl bg-[#FFFFFF] dark:bg-[#0F172A]/75 glass-card border border-[#E2E8F0] dark:border-slate-400/15 shadow-sm overflow-hidden">
    <div class="overflow-x-auto">
        <table class="w-full text-sm text-left">
            <thead class="bg-[#F8FAFC] dark:bg-[#040C1E]/60 text-xs uppercase tracking-wider text-[#64748B] dark:text-[#94A3B8]">
                <tr>
                    <th class="px-4 py-3.5 w-12">No</th>
                    <th class="px-6 py-3.5">Produk</th>
                    <th class="px-6 py-3.5">Toko</th>
                    <th class="px-6 py-3.5">Kategori</th>
                    <th class="px-6 py-3.5">Harga</th>
                    <th class="px-6 py-3.5">Stok</th>
                    <th class="px-6 py-3.5">Rating</th>
                    <th class="px-6 py-3.5">Status</th>
                    <th class="px-6 py-3.5">Aksi</th>
                </tr>
            </thead>
            <tbody class="divide-y divide-[#E2E8F0] dark:divide-slate-400/15">
                @forelse($products as $product)
                    <tr class="hover:bg-slate-50/70 dark:hover:bg-slate-800/30 transition">
                        <td class="px-4 py-3.5 font-mono text-xs text-[#64748B]">{{ $products->firstItem() + $loop->index }}</td>
                        <td class="px-6 py-3.5 font-semibold">
                            <div class="flex items-center gap-3">
                                @if($product->image)
                                    <img src="{{ asset($product->image) }}" alt="{{ $product->name }}" class="w-10 h-10 rounded-xl object-cover border border-[#E2DACD] dark:border-slate-700 bg-white shrink-0">
                                @endif
                                <span>{{ $product->name }}</span>
                            </div>
                        </td>
                        <td class="px-6 py-3.5 text-[#334155] dark:text-[#CBD5E1]">{{ $product->store?->name ?? '-' }}</td>
                        <td class="px-6 py-3.5">{{ $product->category?->name ?? '-' }}</td>
                        <td class="px-6 py-3.5 font-mono">Rp {{ number_format($product->price, 0, ',', '.') }}</td>
                        <td class="px-6 py-3.5 font-mono">{{ $product->stock }}</td>
                        <td class="px-6 py-3.5 font-mono text-xs font-bold text-[#F59E0B]">★ {{ number_format($product->rating ?? 0, 1) }}</td>
                        <td class="px-6 py-3.5">
                            <span class="px-3 py-1 text-xs font-semibold rounded-full {{ $product->is_active ? 'bg-[#10B981]/15 text-[#10B981]' : 'bg-[#EF4444]/15 text-[#EF4444]' }}">
                                {{ $product->is_active ? 'Aktif' : 'Nonaktif' }}
                            </span>
                        </td>
                        <td class="px-6 py-3.5">
                            <form method="POST" action="{{ route('admin.products.toggle', $product->id) }}">
                                @csrf
                                <button class="px-3.5 py-1 text-xs font-semibold rounded-full border border-[#E2E8F0] dark:border-slate-400/25 hover:border-[#00C2FF] transition duration-300">
                                    {{ $product->is_active ? 'Nonaktifkan' : 'Aktifkan' }}
                                </button>
                            </form>
                        </td>
                    </tr>
                @empty
                    <tr><td colspan="7" class="px-6 py-8 text-center text-[#64748B] dark:text-[#94A3B8]">Belum ada produk.</td></tr>
                @endforelse
            </tbody>
        </table>
    </div>
</div>
<div class="mt-4">{{ $products->links() }}</div>
@endsection
