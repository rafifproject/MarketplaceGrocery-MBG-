<!DOCTYPE html>
<html lang="id" class="light">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Login Admin - Marketplace Grocery</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Outfit:wght@700;800;900&display=swap" rel="stylesheet">
    <script src="https://cdn.tailwindcss.com"></script>
    <script>
        tailwind.config = {
            darkMode: 'class',
            theme: {
                extend: {
                    fontFamily: {
                        display: ['Outfit', 'sans-serif'],
                        sans: ['Inter', 'sans-serif'],
                    }
                }
            }
        }
        if (localStorage.getItem('mbg_theme') === 'dark') {
            document.documentElement.classList.add('dark');
        }
    </script>
    <style>
        .glass-card {
            backdrop-filter: blur(16px);
            -webkit-backdrop-filter: blur(16px);
        }
    </style>
</head>
<body class="font-sans bg-[#F4EFE6] dark:bg-[#121614] text-[#26201B] dark:text-slate-100 min-h-screen flex items-center justify-center p-4">
    <div class="w-full max-w-md rounded-3xl bg-[#FCF9F4] dark:bg-[#0F172A]/80 glass-card border border-[#E2DACD] dark:border-slate-400/15 shadow-lg p-8">
        <div class="flex items-center gap-3.5 mb-6">
            <div class="w-14 h-14 rounded-2xl bg-white border border-[#E2DACD] overflow-hidden shrink-0 flex items-center justify-center">
                <img src="{{ asset('images/mbg-logo.png') }}" alt="MBG Logo" class="w-full h-full object-contain scale-125">
            </div>
            <div>
                <h1 class="text-2xl font-display font-extrabold tracking-[-0.02em] text-[#0F382B] dark:text-white">
                    My Big Grocery
                </h1>
                <p class="text-xs text-[#9E3F22] dark:text-slate-400">Pusat Kontrol Database Marketplace</p>
            </div>
        </div>

        @if($errors->any())
            <div class="mb-4 px-4 py-3 rounded-2xl bg-[#EF4444]/10 border border-[#EF4444]/30 text-[#EF4444] text-sm">
                {{ $errors->first() }}
            </div>
        @endif

        <form method="POST" action="{{ route('admin.login.post') }}" class="space-y-4">
            @csrf
            <div>
                <label class="block text-xs font-semibold uppercase tracking-wider text-[#0F382B] dark:text-slate-300 mb-1.5">Email Admin</label>
                <input type="email" name="email" value="{{ old('email') }}" required
                       class="w-full px-4 py-2.5 rounded-2xl bg-[#F4EFE6] dark:bg-[#121614] border border-[#E2DACD] dark:border-slate-400/20 focus:outline-none focus:border-[#0F382B] dark:focus:border-[#00C2FF] transition">
            </div>
            <div>
                <label class="block text-xs font-semibold uppercase tracking-wider text-[#0F382B] dark:text-slate-300 mb-1.5">Password</label>
                <input type="password" name="password" required
                       class="w-full px-4 py-2.5 rounded-2xl bg-[#F4EFE6] dark:bg-[#121614] border border-[#E2DACD] dark:border-slate-400/20 focus:outline-none focus:border-[#0F382B] dark:focus:border-[#00C2FF] transition">
            </div>
            <button type="submit"
                    class="w-full py-3 rounded-full bg-[#0F382B] hover:bg-[#164D3B] text-white font-semibold transition duration-300">
                Masuk ke Dashboard
            </button>
        </form>
    </div>
</body>
</html>
