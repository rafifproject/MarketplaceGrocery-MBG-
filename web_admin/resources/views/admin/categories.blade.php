@extends('admin.layout')
@section('title', 'Kelola Kategori')

@section('content')
<div class="p-6 rounded-2xl bg-[#FFFFFF] dark:bg-[#0F172A]/75 glass-card border border-[#E2E8F0] dark:border-slate-400/15 shadow-sm mb-6">
    <form method="POST" action="{{ route('admin.categories.store') }}" class="flex flex-wrap gap-3">
        @csrf
        <input type="text" name="name" placeholder="Nama kategori baru..." required
               class="flex-1 min-w-[220px] px-4 py-2.5 rounded-full bg-[#F8FAFC] dark:bg-[#040C1E] border border-[#E2E8F0] dark:border-slate-400/20 text-sm focus:outline-none focus:border-[#38BDF8] focus:ring-2 focus:ring-[#38BDF8]/30 transition">
        <button type="submit"
                class="px-6 py-2.5 rounded-full bg-gradient-to-r from-[#00C2FF] to-[#0070F3] text-white text-sm font-semibold shadow-md shadow-[#00C2FF]/20 hover:opacity-95 transition duration-300">
            + Tambah Kategori
        </button>
    </form>
</div>

<div class="rounded-3xl bg-[#FFFFFF] dark:bg-[#0F172A]/75 glass-card border border-[#E2E8F0] dark:border-slate-400/15 shadow-sm overflow-hidden">
    <div class="overflow-x-auto">
        <table class="w-full text-sm text-left">
            <thead class="bg-[#F8FAFC] dark:bg-[#040C1E]/60 text-xs uppercase tracking-wider text-[#64748B] dark:text-[#94A3B8]">
                <tr>
                    <th class="px-4 py-3.5 w-12">No</th>
                    <th class="px-6 py-3.5">Nama</th>
                    <th class="px-6 py-3.5">Slug</th>
                    <th class="px-6 py-3.5">Jumlah Produk</th>
                    <th class="px-6 py-3.5">Aksi</th>
                </tr>
            </thead>
            <tbody class="divide-y divide-[#E2E8F0] dark:divide-slate-400/15">
                @foreach($categories as $category)
                    <tr class="hover:bg-slate-50/70 dark:hover:bg-slate-800/30 transition">
                        <td class="px-4 py-3.5 font-mono text-xs text-[#64748B]">{{ $loop->iteration }}</td>
                        <td class="px-6 py-3.5 font-semibold">{{ $category->name }}</td>
                        <td class="px-6 py-3.5 font-mono text-xs text-[#64748B] dark:text-[#94A3B8]">{{ $category->slug }}</td>
                        <td class="px-6 py-3.5 font-mono">{{ $category->products_count }}</td>
                        <td class="px-6 py-3.5">
                            <form method="POST" action="{{ route('admin.categories.delete', $category->id) }}" onsubmit="return confirm('Hapus kategori ini?')">
                                @csrf
                                @method('DELETE')
                                <button class="px-3.5 py-1 text-xs font-semibold rounded-full border border-[#EF4444]/30 text-[#EF4444] hover:bg-[#EF4444] hover:text-white transition duration-300">
                                    Hapus
                                </button>
                            </form>
                        </td>
                    </tr>
                @endforeach
            </tbody>
        </table>
    </div>
</div>
@endsection
