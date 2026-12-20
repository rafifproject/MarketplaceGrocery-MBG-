@extends('admin.layout')
@section('title', 'Kirim Notifikasi')

@section('content')
<div class="grid grid-cols-1 lg:grid-cols-3 gap-6">
    <div class="p-6 rounded-3xl bg-[#FCF9F4] dark:bg-[#0F172A]/80 glass-card border border-[#E2DACD] dark:border-slate-400/15 shadow-sm">
        <h3 class="font-display font-bold text-lg text-[#0F382B] dark:text-white mb-4">Broadcast / Kirim FCM</h3>
        <form method="POST" action="{{ route('admin.notifications.send') }}" class="space-y-4">
            @csrf
            <div>
                <label class="block text-xs font-semibold uppercase tracking-wider text-[#0F382B] dark:text-slate-300 mb-2">Pilih Role Penerima</label>
                <div class="grid grid-cols-2 gap-2">
                    <button type="button" id="btn-role-buyer" onclick="switchRole('buyer')"
                            class="py-2 rounded-full text-xs font-semibold bg-[#0F382B] text-white transition duration-300">
                        Pembeli ({{ $buyers->count() }})
                    </button>
                    <button type="button" id="btn-role-seller" onclick="switchRole('seller')"
                            class="py-2 rounded-full text-xs font-semibold bg-[#F4EFE6] dark:bg-[#121614] text-[#26201B] dark:text-slate-300 border border-[#E2DACD] dark:border-slate-400/20 transition duration-300">
                        Penjual ({{ $sellers->count() }})
                    </button>
                </div>
            </div>

            <div>
                <label class="block text-xs font-semibold uppercase tracking-wider text-[#0F382B] dark:text-slate-300 mb-1.5">Target Penerima</label>
                <select id="select-buyer" name="target" class="w-full px-4 py-2.5 rounded-2xl bg-[#F4EFE6] dark:bg-[#121614] border border-[#E2DACD] dark:border-slate-400/20 text-sm">
                    <option value="all_buyers">Semua Pembeli</option>
                    @foreach($buyers as $b)
                        <option value="{{ $b->id }}">{{ $b->name }} ({{ $b->email }})</option>
                    @endforeach
                </select>

                <select id="select-seller" class="hidden w-full px-4 py-2.5 rounded-2xl bg-[#F4EFE6] dark:bg-[#121614] border border-[#E2DACD] dark:border-slate-400/20 text-sm">
                    <option value="all_sellers">Semua Penjual</option>
                    @foreach($sellers as $s)
                        <option value="{{ $s->id }}">{{ $s->store?->name ?? $s->name }} ({{ $s->email }})</option>
                    @endforeach
                </select>
            </div>

            <div>
                <label class="block text-xs font-semibold uppercase tracking-wider text-[#0F382B] dark:text-slate-300 mb-1.5">Judul Notifikasi</label>
                <input type="text" name="title" placeholder="Contoh: Promo Spesial Hari Ini!" required
                       class="w-full px-4 py-2.5 rounded-2xl bg-[#F4EFE6] dark:bg-[#121614] border border-[#E2DACD] dark:border-slate-400/20 text-sm">
            </div>
            <div>
                <label class="block text-xs font-semibold uppercase tracking-wider text-[#0F382B] dark:text-slate-300 mb-1.5">Isi Pesan</label>
                <textarea name="message" rows="4" placeholder="Tulis pesan notifikasi..." required
                          class="w-full px-4 py-2.5 rounded-2xl bg-[#F4EFE6] dark:bg-[#121614] border border-[#E2DACD] dark:border-slate-400/20 text-sm"></textarea>
            </div>
            <button type="submit" class="w-full py-2.5 rounded-full bg-[#0F382B] hover:bg-[#164D3B] text-white text-sm font-semibold transition duration-300">
                Kirim Notifikasi
            </button>
        </form>
    </div>

    <div class="lg:col-span-2 rounded-3xl bg-[#FCF9F4] dark:bg-[#0F172A]/80 glass-card border border-[#E2DACD] dark:border-slate-400/15 shadow-sm overflow-hidden">
        <div class="px-6 py-4 border-b border-[#E2DACD] dark:border-slate-400/15">
            <h3 class="font-display font-bold text-lg text-[#0F382B] dark:text-white">Riwayat Notifikasi Terkirim</h3>
        </div>
        <div class="overflow-x-auto">
            <table class="w-full text-sm text-left">
                <thead class="bg-[#F4EFE6] dark:bg-[#040C1E]/60 text-xs uppercase tracking-wider text-[#64748B] dark:text-slate-400">
                    <tr>
                        <th class="px-6 py-3">Penerima</th>
                        <th class="px-6 py-3">Judul</th>
                        <th class="px-6 py-3">Pesan</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-[#E2DACD] dark:divide-slate-400/15">
                    @forelse($recentNotifications as $notif)
                        <tr>
                            <td class="px-6 py-3 font-semibold text-xs">{{ $notif->user?->name ?? '-' }} ({{ $notif->user?->role ?? '-' }})</td>
                            <td class="px-6 py-3 font-medium">{{ $notif->title }}</td>
                            <td class="px-6 py-3 text-xs text-[#64748B] dark:text-slate-300">{{ $notif->message }}</td>
                        </tr>
                    @empty
                        <tr><td colspan="3" class="px-6 py-8 text-center text-[#64748B]">Belum ada notifikasi terkirim.</td></tr>
                    @endforelse
                </tbody>
            </table>
        </div>
    </div>
</div>

<script>
    function switchRole(role) {
        const btnBuyer = document.getElementById('btn-role-buyer');
        const btnSeller = document.getElementById('btn-role-seller');
        const selectBuyer = document.getElementById('select-buyer');
        const selectSeller = document.getElementById('select-seller');

        const activeCls = 'py-2 rounded-full text-xs font-semibold bg-[#0F382B] text-white transition duration-300';
        const idleCls = 'py-2 rounded-full text-xs font-semibold bg-[#F4EFE6] dark:bg-[#121614] text-[#26201B] dark:text-slate-300 border border-[#E2DACD] dark:border-slate-400/20 transition duration-300';

        if (role === 'buyer') {
            btnBuyer.className = activeCls;
            btnSeller.className = idleCls;
            selectBuyer.classList.remove('hidden');
            selectBuyer.setAttribute('name', 'target');
            selectSeller.classList.add('hidden');
            selectSeller.removeAttribute('name');
        } else {
            btnSeller.className = activeCls;
            btnBuyer.className = idleCls;
            selectSeller.classList.remove('hidden');
            selectSeller.setAttribute('name', 'target');
            selectBuyer.classList.add('hidden');
            selectBuyer.removeAttribute('name');
        }
    }
</script>
@endsection
