<!DOCTYPE html>
<html lang="id" class="light">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>@yield('title', 'Web Admin') - Marketplace Grocery</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700;800&family=JetBrains+Mono:wght@400;500;600&family=Outfit:wght@600;700;800;900&display=swap" rel="stylesheet">
    <script src="https://cdn.tailwindcss.com"></script>
    <script>
        tailwind.config = {
            darkMode: 'class',
            theme: {
                extend: {
                    fontFamily: {
                        display: ['Outfit', 'sans-serif'],
                        sans: ['Inter', 'sans-serif'],
                        mono: ['JetBrains Mono', 'monospace'],
                    }
                }
            }
        }
    </script>
    <style>
        ::-webkit-scrollbar { width: 6px; height: 6px; }
        ::-webkit-scrollbar-thumb { background: rgba(102, 98, 91, 0.28); border-radius: 9999px; }
        ::-webkit-scrollbar-thumb:hover { background: rgba(15, 56, 43, 0.45); }
        .glass-card {
            backdrop-filter: blur(16px);
            -webkit-backdrop-filter: blur(16px);
        }
    </style>
    <script>
        if (localStorage.getItem('mbg_theme') === 'dark') {
            document.documentElement.classList.add('dark');
        }
    </script>
</head>
<body class="font-sans bg-[#F4EFE6] text-[#26201B] dark:bg-[#121614] dark:text-slate-100 transition-colors duration-300 antialiased">
    <div class="flex h-[100dvh] overflow-hidden relative">
        <!-- Sidebar (Hijau Deep Forest #0F382B) -->
        <aside class="w-56 shrink-0 bg-[#0F382B] text-[#E6E1D6] border-r border-[#1A4D3C] flex flex-col">
            <div class="p-3 border-b border-[#1A4D3C] flex items-center gap-3">
                <div class="w-11 h-11 rounded-xl bg-[#FCF9F4] overflow-hidden shrink-0 flex items-center justify-center">
                    <img src="{{ asset('images/mbg-logo.png') }}" alt="MBG Logo" class="w-full h-full object-contain scale-125">
                </div>
                <div class="min-w-0">
                    <h1 class="font-display font-extrabold tracking-tight text-[15px] leading-tight text-white">
                        My Big Grocery
                    </h1>
                    <span class="inline-block text-[9px] uppercase tracking-wider font-semibold text-[#00C2FF]">Control Panel</span>
                </div>
            </div>

            <nav class="flex-1 p-3 space-y-1 text-xs font-medium overflow-y-auto">
                @php
                    $navItems = [
                        ['route' => 'admin.dashboard', 'params' => [], 'label' => 'Dashboard', 'active' => request()->routeIs('admin.dashboard')],
                        ['route' => 'admin.users', 'params' => [], 'label' => 'Semua Users', 'active' => request()->routeIs('admin.users') && !request('role')],
                        ['route' => 'admin.users', 'params' => ['role' => 'pembeli'], 'label' => 'Pembeli', 'active' => request()->routeIs('admin.users') && request('role') === 'pembeli'],
                        ['route' => 'admin.stores', 'params' => [], 'label' => 'Toko Penjual', 'active' => request()->routeIs('admin.stores')],
                        ['route' => 'admin.store-revenue', 'params' => [], 'label' => 'Pendapatan Toko', 'active' => request()->routeIs('admin.store-revenue')],
                        ['route' => 'admin.categories', 'params' => [], 'label' => 'Kategori', 'active' => request()->routeIs('admin.categories')],
                        ['route' => 'admin.promos', 'params' => [], 'label' => 'Banner Promo', 'active' => request()->routeIs('admin.promos')],
                        ['route' => 'admin.products', 'params' => [], 'label' => 'Produk', 'active' => request()->routeIs('admin.products')],
                        ['route' => 'admin.orders', 'params' => [], 'label' => 'Pesanan', 'active' => request()->routeIs('admin.orders')],
                        ['route' => 'admin.reviews', 'params' => [], 'label' => 'Ulasan & Rating', 'active' => request()->routeIs('admin.reviews')],
                        ['route' => 'admin.withdrawals', 'params' => [], 'label' => 'Penarikan Dana', 'active' => request()->routeIs('admin.withdrawals')],
                        ['route' => 'admin.notifications', 'params' => [], 'label' => 'Kirim Notifikasi', 'active' => request()->routeIs('admin.notifications')],
                    ];
                @endphp
                @foreach($navItems as $item)
                    @php $active = $item['active']; @endphp
                    <a href="{{ route($item['route'], $item['params']) }}"
                       class="flex items-center justify-between px-3.5 py-2 rounded-full transition duration-300 {{ $active ? 'bg-[#164D3B] text-white font-semibold border border-[#00C2FF]/40' : 'text-[#E6E1D6]/85 hover:bg-[#164D3B]/60 hover:text-white' }}">
                        <span>{{ $item['label'] }}</span>
                        @if($active)
                            <span class="w-1.5 h-1.5 rounded-full bg-[#00C2FF]"></span>
                        @endif
                    </a>
                @endforeach
            </nav>

            <div class="p-3 border-t border-[#1A4D3C] space-y-1.5">
                <button type="button" onclick="toggleTheme()"
                        class="w-full px-3 py-1.5 text-[11px] font-semibold rounded-full border border-[#1A4D3C] text-[#E6E1D6] hover:bg-[#164D3B] transition duration-300">
                    <span id="theme-label">Dark Mode</span>
                </button>
                <form method="POST" action="{{ route('admin.logout') }}">
                    @csrf
                    <button type="submit"
                            class="w-full px-3 py-1.5 text-[11px] font-semibold rounded-full bg-[#EF4444]/15 text-[#FCA5A5] hover:bg-[#EF4444] hover:text-white transition duration-300">
                        Logout
                    </button>
                </form>
            </div>
        </aside>

        <!-- Main Area -->
        <div class="flex-1 flex flex-col min-w-0 overflow-hidden">
            <!-- Topbar -->
            <header class="h-14 shrink-0 px-6 bg-[#FCF9F4] dark:bg-[#0F172A]/80 glass-card border-b border-[#E2DACD] dark:border-slate-400/15 flex items-center justify-between">
                <div>
                    <h2 class="text-lg font-display font-extrabold tracking-[-0.02em] text-[#0F382B] dark:text-white">@yield('title')</h2>
                </div>
                <div class="flex items-center gap-2.5 px-3.5 py-1.5 rounded-full bg-[#F4EFE6] dark:bg-[#121614] border border-[#E2DACD] dark:border-slate-400/20">
                    <span class="w-2 h-2 rounded-full bg-[#10B981]"></span>
                    <span class="text-xs text-[#26201B] dark:text-slate-200">Admin: <strong class="text-[#0F382B] dark:text-[#00C2FF]">{{ auth()->user()->name }}</strong></span>
                </div>
            </header>

            <!-- Main Content -->
            <main class="flex-1 overflow-y-auto p-6">
                <div class="max-w-7xl mx-auto">
                    @if(session('success'))
                        <div class="mb-5 px-4 py-3 rounded-2xl bg-[#10B981]/10 border border-[#10B981]/30 text-[#10B981] text-sm font-medium">
                            {{ session('success') }}
                        </div>
                    @endif
                    @if(session('error'))
                        <div class="mb-5 px-4 py-3 rounded-2xl bg-[#EF4444]/10 border border-[#EF4444]/30 text-[#EF4444] text-sm font-medium">
                            {{ session('error') }}
                        </div>
                    @endif

                    @yield('content')
                </div>
            </main>
        </div>
    </div>

    <script>
        function syncThemeLabel() {
            const isDark = document.documentElement.classList.contains('dark');
            const label = document.getElementById('theme-label');
            if (label) label.textContent = isDark ? 'Light Mode (Cream)' : 'Dark Mode';
        }
        function toggleTheme() {
            document.documentElement.classList.toggle('dark');
            localStorage.setItem('mbg_theme', document.documentElement.classList.contains('dark') ? 'dark' : 'light');
            syncThemeLabel();
        }
        syncThemeLabel();
    </script>
</body>
</html>
