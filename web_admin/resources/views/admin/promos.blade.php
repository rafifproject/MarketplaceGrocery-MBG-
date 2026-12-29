@extends('admin.layout')
@section('title', 'Kelola Banner Promo')

@section('content')
<div class="space-y-6">
    <!-- Form Tambah Banner Promo Baru -->
    <div class="p-6 rounded-3xl bg-white dark:bg-[#0F172A]/75 glass-card border border-[#E2E8F0] dark:border-slate-400/15 shadow-sm">
        <div class="mb-5">
            <h3 class="font-display font-bold text-base text-[#0F172A] dark:text-white">Tambah Banner Promo Baru</h3>
            <p class="text-xs text-[#64748B] dark:text-[#94A3B8] mt-1">
                Rekomendasi ukuran gambar banner: rasio <strong>336 &times; 106</strong> (landscape). Gambar upload otomatis di-resize &amp; dikompres ringan agar cepat tampil di aplikasi <strong>Pembeli &amp; Penjual</strong> dan aman di database.
            </p>
        </div>

        <form method="POST" action="{{ route('admin.promos.store') }}" enctype="multipart/form-data" class="space-y-4">
            @csrf
            <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                <div>
                    <label class="block text-xs font-semibold text-[#334155] dark:text-slate-200 mb-1.5">Judul Promo *</label>
                    <input type="text" name="title" required value="{{ old('title') }}"
                           placeholder="Contoh: Diskon Akhir Bulan 50%"
                           class="w-full px-4 py-2.5 rounded-full bg-[#F8FAFC] dark:bg-[#121614] border border-[#E2E8F0] dark:border-slate-600/40 text-sm text-[#0F172A] dark:text-white focus:outline-none focus:border-[#10B981]">
                </div>

                <div>
                    <label class="block text-xs font-semibold text-[#334155] dark:text-slate-200 mb-1.5">Deskripsi Singkat (Opsional)</label>
                    <input type="text" name="description" value="{{ old('description') }}"
                           placeholder="Contoh: Gratis ongkir tanpa minimal belanja"
                           class="w-full px-4 py-2.5 rounded-full bg-[#F8FAFC] dark:bg-[#121614] border border-[#E2E8F0] dark:border-slate-600/40 text-sm text-[#0F172A] dark:text-white focus:outline-none focus:border-[#10B981]">
                </div>

                <div>
                    <label class="block text-xs font-semibold text-[#334155] dark:text-slate-200 mb-1.5">Upload File Gambar Banner (JPG/PNG/WEBP) — direkomendasikan</label>
                    <input type="file" name="image_file" accept=".jpg,.jpeg,.png,.webp"
                           class="w-full px-3 py-2 rounded-full bg-[#F8FAFC] dark:bg-[#121614] border border-[#E2E8F0] dark:border-slate-600/40 text-xs text-[#475569] dark:text-slate-300 file:mr-3 file:py-1.5 file:px-4 file:rounded-full file:border-0 file:text-xs file:font-semibold file:bg-[#0F382B] file:text-white hover:file:bg-[#164D3B] cursor-pointer">
                </div>

                <div>
                    <label class="block text-xs font-semibold text-[#334155] dark:text-slate-200 mb-1.5">Opsional: URL Gambar (https://...) / Path Asset</label>
                    <input type="text" name="image_url" value="{{ old('image_url') }}"
                           placeholder="https://... atau assets/images/banner_promo_green.png"
                           class="w-full px-4 py-2.5 rounded-full bg-[#F8FAFC] dark:bg-[#121614] border border-[#E2E8F0] dark:border-slate-600/40 text-sm text-[#0F172A] dark:text-white focus:outline-none focus:border-[#10B981]">
                </div>
            </div>

            <div class="flex flex-wrap items-center justify-between gap-4 pt-2">
                <div class="flex flex-wrap items-center gap-5">
                    <div>
                        <label class="block text-xs font-semibold text-[#334155] dark:text-slate-200 mb-1">Urutan Slide</label>
                        <input type="number" name="sort_order" min="0" value="{{ old('sort_order', 0) }}"
                               class="w-24 px-4 py-2 rounded-full bg-[#F8FAFC] dark:bg-[#121614] border border-[#E2E8F0] dark:border-slate-600/40 text-sm font-mono text-[#0F172A] dark:text-white focus:outline-none focus:border-[#10B981]">
                    </div>
                    <label class="inline-flex items-center gap-2.5 cursor-pointer pt-5">
                        <input type="checkbox" name="is_active" value="1" checked
                               class="w-4 h-4 rounded accent-[#0F382B]">
                        <span class="text-xs font-semibold text-[#0F172A] dark:text-slate-200">Tampilkan di Pembeli &amp; Penjual (Aktif)</span>
                    </label>
                </div>

                <button type="submit"
                        class="px-5 py-2.5 rounded-full bg-[#0EA5E9] hover:bg-[#0284C7] text-white text-sm font-semibold shadow-sm transition">
                    + Tambah Banner Promo
                </button>
            </div>
        </form>
    </div>

    <!-- Tabel Daftar Banner Promo -->
    <div class="rounded-3xl bg-white dark:bg-[#0F172A]/75 glass-card border border-[#E2E8F0] dark:border-slate-400/15 shadow-sm overflow-hidden">
        <div class="overflow-x-auto">
            <table class="w-full text-sm text-left">
                <thead class="bg-[#F8FAFC] dark:bg-[#040C1E]/60 text-[11px] uppercase tracking-wider text-[#64748B] dark:text-[#94A3B8]">
                    <tr>
                        <th class="px-5 py-3.5">Urutan</th>
                        <th class="px-5 py-3.5">Preview</th>
                        <th class="px-5 py-3.5">Judul &amp; Deskripsi</th>
                        <th class="px-5 py-3.5">Status</th>
                        <th class="px-5 py-3.5 text-right">Aksi</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-[#E2E8F0] dark:divide-slate-400/15">
                    @forelse($promos as $promo)
                        @php
                            $isAsset = \Illuminate\Support\Str::startsWith($promo->image, 'assets/');
                        @endphp
                        <tr class="hover:bg-slate-50/70 dark:hover:bg-slate-800/30 transition">
                            <td class="px-5 py-4 text-xs font-mono font-semibold text-[#475569] dark:text-slate-300">
                                {{ $promo->sort_order }}
                            </td>
                            <td class="px-5 py-4">
                                @if($isAsset)
                                    <div class="w-40 h-14 rounded-xl bg-slate-100 dark:bg-slate-800 border border-dashed border-slate-300 dark:border-slate-600 flex flex-col items-center justify-center px-2 text-center">
                                        <span class="text-[9px] font-bold uppercase tracking-wider text-[#475569] dark:text-slate-300">Asset Aplikasi</span>
                                        <span class="text-[10px] font-mono text-[#64748B] dark:text-slate-400 truncate max-w-full">{{ basename($promo->image) }}</span>
                                    </div>
                                @else
                                    <div class="w-40 h-14 rounded-xl overflow-hidden border border-[#E2E8F0] dark:border-slate-700 bg-slate-100 dark:bg-slate-800">
                                        <img src="{{ $promo->image }}" alt="{{ $promo->title }}" class="w-full h-full object-cover">
                                    </div>
                                @endif
                            </td>
                            <td class="px-5 py-4">
                                <p class="font-semibold text-[#0F172A] dark:text-white">{{ $promo->title }}</p>
                                @if($promo->description)
                                    <p class="text-xs text-[#64748B] dark:text-[#94A3B8] mt-0.5">{{ $promo->description }}</p>
                                @endif
                                <p class="text-[11px] text-[#94A3B8] mt-1">
                                    Diperbarui: {{ $promo->updated_at?->copy()->setTimezone('Asia/Jakarta')->format('d M Y, H:i') }} WIB
                                </p>
                            </td>
                            <td class="px-5 py-4">
                                @if($promo->is_active)
                                    <span class="px-3 py-1 text-xs font-semibold rounded-full bg-[#10B981]/15 text-[#059669] dark:text-[#34D399]">Aktif</span>
                                @else
                                    <span class="px-3 py-1 text-xs font-semibold rounded-full bg-slate-200 dark:bg-slate-700 text-[#64748B] dark:text-slate-300">Nonaktif</span>
                                @endif
                            </td>
                            <td class="px-5 py-4 text-right whitespace-nowrap space-x-1.5">
                                @php
                                    $editPayload = [
                                        'id' => $promo->id,
                                        'title' => $promo->title,
                                        'description' => $promo->description ?? '',
                                        'image' => ($isAsset || \Illuminate\Support\Str::startsWith($promo->image, 'http')) ? $promo->image : '',
                                        'sort_order' => $promo->sort_order,
                                        'is_active' => (bool) $promo->is_active,
                                    ];
                                @endphp
                                <button type="button"
                                        data-promo="{{ json_encode($editPayload) }}"
                                        onclick="openEditPromo(JSON.parse(this.dataset.promo))"
                                        class="px-3.5 py-1.5 rounded-full bg-[#0EA5E9]/10 text-[#0284C7] dark:text-[#38BDF8] hover:bg-[#0EA5E9] hover:text-white text-xs font-semibold transition">
                                    Edit
                                </button>
                                <form method="POST" action="{{ route('admin.promos.delete', $promo->id) }}" class="inline" onsubmit="return confirm('Hapus banner promo ini?')">
                                    @csrf
                                    @method('DELETE')
                                    <button type="submit"
                                            class="px-3.5 py-1.5 rounded-full bg-[#EF4444]/10 text-[#EF4444] hover:bg-[#EF4444] hover:text-white text-xs font-semibold transition">
                                        Hapus
                                    </button>
                                </form>
                            </td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="5" class="px-5 py-10 text-center text-[#64748B] dark:text-[#94A3B8]">
                                Belum ada banner promo. Tambahkan banner di atas.
                            </td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>
    </div>
</div>

<!-- Modal Edit Banner Promo -->
<div id="editPromoModal" class="fixed inset-0 z-50 hidden items-center justify-center bg-black/50 p-4">
    <div class="w-full max-w-lg rounded-3xl bg-white dark:bg-[#0F172A] border border-[#E2E8F0] dark:border-slate-700 p-6 shadow-xl">
        <div class="flex items-center justify-between mb-4">
            <h3 class="font-display font-bold text-lg text-[#0F172A] dark:text-white">Edit Banner Promo</h3>
            <button type="button" onclick="closeEditPromo()" class="text-[#64748B] hover:text-[#0F172A] dark:hover:text-white text-xl leading-none">&times;</button>
        </div>

        <form id="editPromoForm" method="POST" enctype="multipart/form-data" class="space-y-4">
            @csrf
            @method('PUT')
            <div>
                <label class="block text-xs font-semibold text-[#334155] dark:text-slate-200 mb-1">Judul Promo *</label>
                <input type="text" name="title" id="edit-promo-title" required
                       class="w-full px-4 py-2 rounded-full bg-[#F8FAFC] dark:bg-[#121614] border border-[#E2E8F0] dark:border-slate-600/40 text-sm text-[#0F172A] dark:text-white">
            </div>
            <div>
                <label class="block text-xs font-semibold text-[#334155] dark:text-slate-200 mb-1">Deskripsi Singkat</label>
                <input type="text" name="description" id="edit-promo-description"
                       class="w-full px-4 py-2 rounded-full bg-[#F8FAFC] dark:bg-[#121614] border border-[#E2E8F0] dark:border-slate-600/40 text-sm text-[#0F172A] dark:text-white">
            </div>
            <div>
                <label class="block text-xs font-semibold text-[#334155] dark:text-slate-200 mb-1">Ganti File Gambar (Opsional)</label>
                <input type="file" name="image_file" accept=".jpg,.jpeg,.png,.webp"
                       class="w-full px-3 py-2 rounded-full bg-[#F8FAFC] dark:bg-[#121614] border border-[#E2E8F0] dark:border-slate-600/40 text-xs text-[#475569] dark:text-slate-300 file:mr-3 file:py-1 file:px-3 file:rounded-full file:border-0 file:bg-[#0F382B] file:text-white">
            </div>
            <div>
                <label class="block text-xs font-semibold text-[#334155] dark:text-slate-200 mb-1">Atau Ganti URL / Path Asset (Opsional)</label>
                <input type="text" name="image_url" id="edit-promo-image-url"
                       class="w-full px-4 py-2 rounded-full bg-[#F8FAFC] dark:bg-[#121614] border border-[#E2E8F0] dark:border-slate-600/40 text-sm text-[#0F172A] dark:text-white">
            </div>
            <div class="flex items-center gap-6">
                <div>
                    <label class="block text-xs font-semibold text-[#334155] dark:text-slate-200 mb-1">Urutan Slide</label>
                    <input type="number" name="sort_order" id="edit-promo-sort" min="0"
                           class="w-24 px-4 py-2 rounded-full bg-[#F8FAFC] dark:bg-[#121614] border border-[#E2E8F0] dark:border-slate-600/40 text-sm font-mono text-[#0F172A] dark:text-white">
                </div>
                <label class="inline-flex items-center gap-2 cursor-pointer pt-5">
                    <input type="checkbox" name="is_active" id="edit-promo-active" value="1" class="w-4 h-4 rounded accent-[#0F382B]">
                    <span class="text-xs font-semibold text-[#0F172A] dark:text-slate-200">Aktif</span>
                </label>
            </div>

            <div class="flex justify-end gap-2 pt-3">
                <button type="button" onclick="closeEditPromo()"
                        class="px-4 py-2 rounded-full bg-slate-200 dark:bg-slate-700 text-xs font-semibold text-[#334155] dark:text-slate-200">
                    Batal
                </button>
                <button type="submit"
                        class="px-5 py-2 rounded-full bg-[#0F382B] hover:bg-[#164D3B] text-white text-xs font-semibold">
                    Simpan Perubahan
                </button>
            </div>
        </form>
    </div>
</div>

<script>
    const PROMO_BASE_URL = @json(url('admin/promos'));
    function openEditPromo(p) {
        document.getElementById('editPromoForm').action = `${PROMO_BASE_URL}/${p.id}`;
        document.getElementById('edit-promo-title').value = p.title || '';
        document.getElementById('edit-promo-description').value = p.description || '';
        document.getElementById('edit-promo-image-url').value = p.image || '';
        document.getElementById('edit-promo-sort').value = p.sort_order ?? 0;
        document.getElementById('edit-promo-active').checked = !!p.is_active;
        const modal = document.getElementById('editPromoModal');
        modal.classList.remove('hidden');
        modal.classList.add('flex');
    }
    function closeEditPromo() {
        const modal = document.getElementById('editPromoModal');
        modal.classList.add('hidden');
        modal.classList.remove('flex');
    }
</script>
@endsection
