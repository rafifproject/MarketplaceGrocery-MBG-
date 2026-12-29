@extends('admin.layout')
@section('title', 'Pendapatan Toko')

@section('content')
<div class="space-y-6">
    <!-- Top Realtime Control Bar -->
    <div class="flex flex-wrap items-center justify-between gap-3">
        <div class="flex flex-wrap items-center gap-3">
            <span class="inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-[#10B981]/15 text-[#059669] dark:text-[#34D399] text-xs font-semibold">
                <span class="w-2 h-2 rounded-full bg-[#10B981] animate-pulse"></span>
                Live Database
            </span>
            <span class="text-xs text-[#64748B] dark:text-[#94A3B8]">
                Terakhir diperbarui: <strong id="rev-updated-at" class="font-mono text-[#0F172A] dark:text-slate-200">{{ $initialData['updated_at'] }}</strong>
            </span>
        </div>

        <div class="flex flex-wrap items-center gap-2.5">
            <!-- Period Tabs -->
            <div class="inline-flex items-center p-1 rounded-full bg-white dark:bg-[#0F172A]/80 border border-[#E2E8F0] dark:border-slate-400/20 shadow-sm">
                <button type="button" data-period="daily" onclick="setPeriod('daily')"
                        class="period-btn px-3.5 py-1.5 rounded-full text-xs font-semibold transition">
                    Harian (7 Hari)
                </button>
                <button type="button" data-period="monthly" onclick="setPeriod('monthly')"
                        class="period-btn px-3.5 py-1.5 rounded-full text-xs font-semibold transition">
                    Bulanan (12 Bln)
                </button>
                <button type="button" data-period="yearly" onclick="setPeriod('yearly')"
                        class="period-btn px-3.5 py-1.5 rounded-full text-xs font-semibold transition">
                    Tahunan (5 Thn)
                </button>
            </div>

            <!-- Store Filter -->
            <select id="store-filter" onchange="setStoreFilter(this.value)"
                    class="px-3.5 py-2 rounded-full bg-white dark:bg-[#0F172A]/80 border border-[#E2E8F0] dark:border-slate-400/20 text-xs font-semibold text-[#0F172A] dark:text-white shadow-sm focus:outline-none">
                <option value="">Semua Toko</option>
                @foreach($initialData['stores_dropdown'] as $st)
                    <option value="{{ $st['id'] }}" @selected($selectedStoreId == $st['id'])>{{ $st['name'] }}</option>
                @endforeach
            </select>

            <!-- Auto-Refresh Toggle -->
            <button type="button" id="auto-refresh-btn" onclick="toggleAutoRefresh()"
                    class="px-3.5 py-2 rounded-full bg-[#10B981]/15 text-[#059669] dark:text-[#34D399] border border-[#10B981]/30 text-xs font-semibold transition">
                Auto-Refresh: ON (5d)
            </button>

            <!-- Manual Refresh -->
            <button type="button" onclick="fetchRevenueData(true)"
                    class="px-4 py-2 rounded-full bg-[#0F382B] hover:bg-[#164D3B] text-white text-xs font-semibold shadow-sm transition">
                Refresh
            </button>
        </div>
    </div>

    <!-- 4 Summary KPI Cards -->
    <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-5">
        <div class="p-5 rounded-2xl bg-white dark:bg-[#0F172A]/75 glass-card border border-[#E2E8F0] dark:border-slate-400/15 shadow-sm">
            <p class="text-[11px] font-semibold uppercase tracking-wider text-[#64748B] dark:text-[#94A3B8]">Total Pendapatan Selesai</p>
            <p id="kpi-total-revenue" class="text-2xl font-mono font-bold tracking-tight mt-2 text-[#10B981]">
                Rp {{ number_format($initialData['summary']['total_revenue'], 0, ',', '.') }}
            </p>
            <span id="kpi-store-badge" class="inline-block mt-3 px-2.5 py-0.5 text-[11px] font-semibold rounded-full bg-[#10B981]/15 text-[#059669] dark:text-[#34D399]">
                {{ $initialData['selected_store_name'] }}
            </span>
        </div>

        <div class="p-5 rounded-2xl bg-white dark:bg-[#0F172A]/75 glass-card border border-[#E2E8F0] dark:border-slate-400/15 shadow-sm">
            <p class="text-[11px] font-semibold uppercase tracking-wider text-[#64748B] dark:text-[#94A3B8]">Pendapatan Hari Ini</p>
            <p id="kpi-today-revenue" class="text-2xl font-mono font-bold tracking-tight mt-2 text-[#2563EB] dark:text-[#38BDF8]">
                Rp {{ number_format($initialData['summary']['today_revenue'], 0, ',', '.') }}
            </p>
            <span class="inline-block mt-3 px-2.5 py-0.5 text-[11px] font-semibold rounded-full bg-[#38BDF8]/15 text-[#0284C7] dark:text-[#38BDF8]">
                Hari Ini (WIB)
            </span>
        </div>

        <div class="p-5 rounded-2xl bg-white dark:bg-[#0F172A]/75 glass-card border border-[#E2E8F0] dark:border-slate-400/15 shadow-sm">
            <p class="text-[11px] font-semibold uppercase tracking-wider text-[#64748B] dark:text-[#94A3B8]">Pesanan Selesai</p>
            <p id="kpi-completed-orders" class="text-3xl font-display font-extrabold tracking-tight mt-1.5 text-[#0F172A] dark:text-white">
                {{ $initialData['summary']['completed_orders'] }}
            </p>
            <span id="kpi-total-stores" class="inline-block mt-2.5 px-2.5 py-0.5 text-[11px] font-semibold rounded-full bg-[#F59E0B]/15 text-[#D97706] dark:text-[#FBBF24]">
                {{ $initialData['summary']['total_stores'] }} Toko Terdaftar
            </span>
        </div>

        <div class="p-5 rounded-2xl bg-white dark:bg-[#0F172A]/75 glass-card border border-[#E2E8F0] dark:border-slate-400/15 shadow-sm">
            <p class="text-[11px] font-semibold uppercase tracking-wider text-[#64748B] dark:text-[#94A3B8]">Toko Pendapatan Tertinggi</p>
            <p id="kpi-top-store-name" class="text-lg font-display font-extrabold tracking-tight mt-2 text-[#0F172A] dark:text-white truncate">
                {{ $initialData['summary']['top_store_name'] }}
            </p>
            <p id="kpi-top-store-revenue" class="text-sm font-mono font-semibold mt-1 text-[#10B981]">
                Rp {{ number_format($initialData['summary']['top_store_revenue'], 0, ',', '.') }}
            </p>
        </div>
    </div>

    <!-- Charts Grid -->
    <div class="grid grid-cols-1 lg:grid-cols-3 gap-5">
        <!-- Left 2/3: Multi-line Realtime Trend -->
        <div class="lg:col-span-2 p-6 rounded-3xl bg-white dark:bg-[#0F172A]/75 glass-card border border-[#E2E8F0] dark:border-slate-400/15 shadow-sm">
            <div class="mb-4">
                <h3 class="font-display font-bold text-base text-[#0F172A] dark:text-white">Grafik Tren Penjualan Realtime per Toko</h3>
                <p id="trend-subtitle" class="text-xs text-[#64748B] dark:text-[#94A3B8] mt-0.5">
                    Pesanan berstatus selesai (7 hari terakhir) langsung dari database
                </p>
            </div>
            <div class="h-72 relative">
                <canvas id="trendChart"></canvas>
            </div>
        </div>

        <!-- Right 1/3: Horizontal Bar Comparison -->
        <div class="p-6 rounded-3xl bg-white dark:bg-[#0F172A]/75 glass-card border border-[#E2E8F0] dark:border-slate-400/15 shadow-sm">
            <div class="mb-4">
                <h3 class="font-display font-bold text-base text-[#0F172A] dark:text-white">Perbandingan Omzet Toko</h3>
                <p class="text-xs text-[#64748B] dark:text-[#94A3B8] mt-0.5">
                    Akumulasi total pendapatan setiap toko
                </p>
            </div>
            <div class="h-72 relative">
                <canvas id="comparisonChart"></canvas>
            </div>
        </div>
    </div>

    <!-- Store Revenue Breakdown Table -->
    <div class="rounded-3xl bg-white dark:bg-[#0F172A]/75 glass-card border border-[#E2E8F0] dark:border-slate-400/15 shadow-sm overflow-hidden">
        <div class="px-6 py-4 border-b border-[#E2E8F0] dark:border-slate-400/15">
            <h3 class="font-display font-bold text-base text-[#0F172A] dark:text-white">Rincian Pendapatan Masing-Masing Toko</h3>
            <p class="text-xs text-[#64748B] dark:text-[#94A3B8] mt-0.5">
                Terurut dari pendapatan tertinggi &amp; otomatis tersinkron dengan database
            </p>
        </div>
        <div class="overflow-x-auto">
            <table class="w-full text-sm text-left">
                <thead class="bg-[#F8FAFC] dark:bg-[#040C1E]/60 text-[11px] uppercase tracking-wider text-[#64748B] dark:text-[#94A3B8]">
                    <tr>
                        <th class="px-5 py-3.5">#</th>
                        <th class="px-5 py-3.5">Toko</th>
                        <th class="px-5 py-3.5">Status</th>
                        <th class="px-5 py-3.5 text-center">Selesai</th>
                        <th class="px-5 py-3.5 text-center">Aktif</th>
                        <th class="px-5 py-3.5 text-right">Bulan Ini</th>
                        <th class="px-5 py-3.5 text-right">Saldo Dompet</th>
                        <th class="px-5 py-3.5 text-right">Total Pendapatan</th>
                        <th class="px-5 py-3.5">Kontribusi</th>
                    </tr>
                </thead>
                <tbody id="revenue-table-body" class="divide-y divide-[#E2E8F0] dark:divide-slate-400/15">
                    @forelse($initialData['table'] as $row)
                        <tr class="hover:bg-slate-50/70 dark:hover:bg-slate-800/30 transition">
                            <td class="px-5 py-3.5 text-xs font-semibold text-[#64748B]">{{ $row['rank'] }}</td>
                            <td class="px-5 py-3.5">
                                <div class="flex items-center gap-2.5">
                                    <span class="w-2.5 h-2.5 rounded-full shrink-0" style="background-color: {{ $row['color'] }}"></span>
                                    <div class="min-w-0">
                                        <p class="font-semibold text-[#0F172A] dark:text-white truncate">{{ $row['name'] }}</p>
                                        <p class="text-[11px] text-[#64748B] dark:text-[#94A3B8] truncate">{{ $row['email'] }}</p>
                                    </div>
                                </div>
                            </td>
                            <td class="px-5 py-3.5">
                                @if($row['is_verified'])
                                    <span class="px-2.5 py-0.5 text-[11px] font-semibold rounded-full bg-[#10B981]/15 text-[#059669] dark:text-[#34D399]">Terverifikasi</span>
                                @else
                                    <span class="px-2.5 py-0.5 text-[11px] font-semibold rounded-full bg-[#F59E0B]/15 text-[#D97706]">Belum Verifikasi</span>
                                @endif
                            </td>
                            <td class="px-5 py-3.5 text-center font-semibold text-[#0F172A] dark:text-white">{{ $row['completed_orders'] }}</td>
                            <td class="px-5 py-3.5 text-center font-semibold text-[#2563EB] dark:text-[#38BDF8]">{{ $row['active_orders'] }}</td>
                            <td class="px-5 py-3.5 text-right font-mono text-xs text-[#334155] dark:text-slate-200">Rp {{ number_format($row['month_revenue'], 0, ',', '.') }}</td>
                            <td class="px-5 py-3.5 text-right font-mono text-xs text-[#334155] dark:text-slate-200">Rp {{ number_format($row['wallet_balance'], 0, ',', '.') }}</td>
                            <td class="px-5 py-3.5 text-right font-mono text-sm font-bold text-[#10B981]">Rp {{ number_format($row['total_revenue'], 0, ',', '.') }}</td>
                            <td class="px-5 py-3.5">
                                <div class="flex items-center gap-2.5 min-w-[110px]">
                                    <div class="flex-1 h-2 rounded-full bg-slate-200 dark:bg-slate-700 overflow-hidden">
                                        <div class="h-full rounded-full" style="width: {{ min($row['contribution'], 100) }}%; background-color: {{ $row['color'] }}"></div>
                                    </div>
                                    <span class="text-xs font-mono font-semibold text-[#475569] dark:text-slate-300 w-10 text-right">{{ number_format($row['contribution'], 1) }}%</span>
                                </div>
                            </td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="9" class="px-5 py-8 text-center text-[#64748B] dark:text-[#94A3B8]">Belum ada data toko.</td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>
    </div>
</div>

<script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.1/dist/chart.umd.min.js"></script>
<script>
    const DATA_URL = @json(route('admin.store-revenue.data'));
    let currentPeriod = @json($period);
    let currentStoreId = @json($selectedStoreId ? (string) $selectedStoreId : '');
    let autoRefreshOn = true;
    let refreshTimer = null;
    let trendChart = null;
    let comparisonChart = null;

    function formatRupiah(num) {
        return 'Rp ' + Number(num || 0).toLocaleString('id-ID');
    }

    function formatCompactRupiah(num) {
        const val = Number(num || 0);
        if (val >= 1000000) return 'Rp' + (val / 1000000).toFixed(1) + 'jt';
        if (val >= 1000) return 'Rp' + Math.round(val / 1000) + 'rb';
        return 'Rp' + val;
    }

    function escapeHtml(str) {
        return String(str ?? '').replace(/[&<>"']/g, m => ({
            '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;'
        }[m]));
    }

    function syncPeriodButtons() {
        document.querySelectorAll('.period-btn').forEach(btn => {
            const active = btn.dataset.period === currentPeriod;
            btn.className = 'period-btn px-3.5 py-1.5 rounded-full text-xs font-semibold transition ' + (
                active
                    ? 'bg-[#0F382B] text-white shadow-sm'
                    : 'text-[#475569] dark:text-slate-300 hover:bg-slate-100 dark:hover:bg-slate-800'
            );
        });

        const sub = document.getElementById('trend-subtitle');
        if (sub) {
            const desc = currentPeriod === 'monthly'
                ? '12 bulan terakhir'
                : (currentPeriod === 'yearly' ? '5 tahun terakhir' : '7 hari terakhir');
            sub.textContent = `Pesanan berstatus selesai (${desc}) langsung dari database`;
        }
    }

    function setPeriod(period) {
        currentPeriod = period;
        syncPeriodButtons();
        fetchRevenueData(false);
    }

    function setStoreFilter(val) {
        currentStoreId = val;
        fetchRevenueData(false);
    }

    function toggleAutoRefresh() {
        autoRefreshOn = !autoRefreshOn;
        const btn = document.getElementById('auto-refresh-btn');
        if (btn) {
            btn.textContent = autoRefreshOn ? 'Auto-Refresh: ON (5d)' : 'Auto-Refresh: OFF';
            btn.className = autoRefreshOn
                ? 'px-3.5 py-2 rounded-full bg-[#10B981]/15 text-[#059669] dark:text-[#34D399] border border-[#10B981]/30 text-xs font-semibold transition'
                : 'px-3.5 py-2 rounded-full bg-slate-200 dark:bg-slate-800 text-[#64748B] dark:text-slate-400 border border-slate-300 dark:border-slate-700 text-xs font-semibold transition';
        }
        restartAutoRefresh();
    }

    function restartAutoRefresh() {
        if (refreshTimer) clearInterval(refreshTimer);
        if (autoRefreshOn) {
            refreshTimer = setInterval(() => fetchRevenueData(false), 5000);
        }
    }

    function renderCharts(data) {
        const isDark = document.documentElement.classList.contains('dark');
        const gridColor = isDark ? 'rgba(148, 163, 184, 0.12)' : 'rgba(148, 163, 184, 0.2)';
        const tickColor = isDark ? '#94A3B8' : '#64748B';

        const trendCtx = document.getElementById('trendChart').getContext('2d');
        const trendDatasets = (data.series || []).map(s => ({
            label: s.label,
            data: s.data,
            borderColor: s.color,
            backgroundColor: s.color + '22',
            borderWidth: 2.5,
            tension: 0.35,
            pointRadius: 3.5,
            pointHoverRadius: 5.5,
            pointBackgroundColor: '#FFFFFF',
            pointBorderColor: s.color,
            pointBorderWidth: 2,
            fill: false,
        }));

        if (trendChart) {
            trendChart.data.labels = data.labels || [];
            trendChart.data.datasets = trendDatasets;
            trendChart.update('none');
        } else {
            trendChart = new Chart(trendCtx, {
                type: 'line',
                data: { labels: data.labels || [], datasets: trendDatasets },
                options: {
                    responsive: true,
                    maintainAspectRatio: false,
                    interaction: { mode: 'index', intersect: false },
                    plugins: {
                        legend: {
                            position: 'bottom',
                            labels: { boxWidth: 12, boxHeight: 12, usePointStyle: false, color: tickColor, font: { size: 11 } }
                        },
                        tooltip: {
                            callbacks: {
                                label: ctx => `${ctx.dataset.label}: ${formatRupiah(ctx.parsed.y)}`
                            }
                        }
                    },
                    scales: {
                        x: { grid: { color: gridColor }, ticks: { color: tickColor, font: { size: 11 } } },
                        y: {
                            beginAtZero: true,
                            grid: { color: gridColor },
                            ticks: {
                                color: tickColor,
                                font: { size: 11 },
                                callback: v => 'Rp' + Number(v).toLocaleString('id-ID')
                            }
                        }
                    }
                }
            });
        }

        const compCtx = document.getElementById('comparisonChart').getContext('2d');
        const compItems = data.comparison || [];
        const compLabels = compItems.map(i => i.name);
        const compValues = compItems.map(i => i.revenue);
        const compColors = compItems.map(i => i.color);

        if (comparisonChart) {
            comparisonChart.data.labels = compLabels;
            comparisonChart.data.datasets[0].data = compValues;
            comparisonChart.data.datasets[0].backgroundColor = compColors;
            comparisonChart.update('none');
        } else {
            comparisonChart = new Chart(compCtx, {
                type: 'bar',
                data: {
                    labels: compLabels,
                    datasets: [{
                        label: 'Omzet',
                        data: compValues,
                        backgroundColor: compColors,
                        borderRadius: 8,
                        barPercentage: 0.65,
                    }]
                },
                options: {
                    indexAxis: 'y',
                    responsive: true,
                    maintainAspectRatio: false,
                    plugins: {
                        legend: { display: false },
                        tooltip: {
                            callbacks: {
                                label: ctx => formatRupiah(ctx.parsed.x)
                            }
                        }
                    },
                    scales: {
                        x: {
                            beginAtZero: true,
                            grid: { color: gridColor },
                            ticks: {
                                color: tickColor,
                                font: { size: 10 },
                                callback: v => formatCompactRupiah(v)
                            }
                        },
                        y: {
                            grid: { display: false },
                            ticks: { color: tickColor, font: { size: 11, weight: '600' } }
                        }
                    }
                }
            });
        }
    }

    function renderAll(data) {
        document.getElementById('rev-updated-at').textContent = data.updated_at || '-';
        document.getElementById('kpi-total-revenue').textContent = formatRupiah(data.summary?.total_revenue);
        document.getElementById('kpi-today-revenue').textContent = formatRupiah(data.summary?.today_revenue);
        document.getElementById('kpi-completed-orders').textContent = data.summary?.completed_orders ?? 0;
        document.getElementById('kpi-total-stores').textContent = `${data.summary?.total_stores ?? 0} Toko Terdaftar`;
        document.getElementById('kpi-store-badge').textContent = data.selected_store_name || 'Semua Toko';
        document.getElementById('kpi-top-store-name').textContent = data.summary?.top_store_name || '-';
        document.getElementById('kpi-top-store-revenue').textContent = formatRupiah(data.summary?.top_store_revenue);

        const tbody = document.getElementById('revenue-table-body');
        const rows = data.table || [];
        if (rows.length === 0) {
            tbody.innerHTML = '<tr><td colspan="9" class="px-5 py-8 text-center text-[#64748B] dark:text-[#94A3B8]">Belum ada data toko.</td></tr>';
        } else {
            tbody.innerHTML = rows.map(r => `
                <tr class="hover:bg-slate-50/70 dark:hover:bg-slate-800/30 transition">
                    <td class="px-5 py-3.5 text-xs font-semibold text-[#64748B]">${r.rank}</td>
                    <td class="px-5 py-3.5">
                        <div class="flex items-center gap-2.5">
                            <span class="w-2.5 h-2.5 rounded-full shrink-0" style="background-color: ${escapeHtml(r.color)}"></span>
                            <div class="min-w-0">
                                <p class="font-semibold text-[#0F172A] dark:text-white truncate">${escapeHtml(r.name)}</p>
                                <p class="text-[11px] text-[#64748B] dark:text-[#94A3B8] truncate">${escapeHtml(r.email)}</p>
                            </div>
                        </div>
                    </td>
                    <td class="px-5 py-3.5">
                        ${r.is_verified
                            ? '<span class="px-2.5 py-0.5 text-[11px] font-semibold rounded-full bg-[#10B981]/15 text-[#059669] dark:text-[#34D399]">Terverifikasi</span>'
                            : '<span class="px-2.5 py-0.5 text-[11px] font-semibold rounded-full bg-[#F59E0B]/15 text-[#D97706]">Belum Verifikasi</span>'}
                    </td>
                    <td class="px-5 py-3.5 text-center font-semibold text-[#0F172A] dark:text-white">${r.completed_orders}</td>
                    <td class="px-5 py-3.5 text-center font-semibold text-[#2563EB] dark:text-[#38BDF8]">${r.active_orders}</td>
                    <td class="px-5 py-3.5 text-right font-mono text-xs text-[#334155] dark:text-slate-200">${formatRupiah(r.month_revenue)}</td>
                    <td class="px-5 py-3.5 text-right font-mono text-xs text-[#334155] dark:text-slate-200">${formatRupiah(r.wallet_balance)}</td>
                    <td class="px-5 py-3.5 text-right font-mono text-sm font-bold text-[#10B981]">${formatRupiah(r.total_revenue)}</td>
                    <td class="px-5 py-3.5">
                        <div class="flex items-center gap-2.5 min-w-[110px]">
                            <div class="flex-1 h-2 rounded-full bg-slate-200 dark:bg-slate-700 overflow-hidden">
                                <div class="h-full rounded-full" style="width: ${Math.min(Number(r.contribution || 0), 100)}%; background-color: ${escapeHtml(r.color)}"></div>
                            </div>
                            <span class="text-xs font-mono font-semibold text-[#475569] dark:text-slate-300 w-10 text-right">${Number(r.contribution || 0).toFixed(1)}%</span>
                        </div>
                    </td>
                </tr>
            `).join('');
        }

        renderCharts(data);
    }

    async function fetchRevenueData() {
        try {
            const params = new URLSearchParams({ period: currentPeriod });
            if (currentStoreId) params.set('store_id', currentStoreId);
            const res = await fetch(`${DATA_URL}?${params.toString()}`, {
                headers: { 'Accept': 'application/json' }
            });
            if (!res.ok) return;
            const json = await res.json();
            renderAll(json);
        } catch (e) {}
    }

    syncPeriodButtons();
    renderCharts(@json($initialData));
    restartAutoRefresh();
</script>
@endsection
