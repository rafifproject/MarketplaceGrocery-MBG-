import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import '../services/fcm_service.dart';
import '../widgets/mbg_background.dart';
import 'penjual_notification_screen.dart';
import 'penjual_produk_menu_screen.dart';
import 'penjual_chat_screen.dart';
import 'penjual_profile_screen.dart';
import 'total_pendapatan_screen.dart';
import 'pesanan_masuk_screen.dart';
import 'produk_terlaris_screen.dart';

class PenjualHomeScreen extends StatefulWidget {
  final VoidCallback onLogout;

  const PenjualHomeScreen({super.key, required this.onLogout});

  @override
  State<PenjualHomeScreen> createState() => _PenjualHomeScreenState();
}

class _PenjualHomeScreenState extends State<PenjualHomeScreen> {
  static const Color brandGreen = Color(0xFF01A852);

  int _currentIndex = 0;
  bool _hideBottomNav = false;
  String? _storeAvatar;

  List<Map<String, dynamic>> _incomingOrders = [];
  int _monthlyRevenue = 0;
  int _pendingOrdersCount = 0;
  List<Map<String, dynamic>> _topProducts = [];
  int _topProductIndex = 0;
  Timer? _topProductTimer;
  List<String> _promoBanners = [
    'assets/images/banner_promo_green.png',
    'assets/images/banner_promo_blue.png',
  ];
  int _currentPromoIndex = 0;
  Timer? _promoBannerTimer;
  Timer? _promoSyncTimer;
  final PageController _promoPageController = PageController();
  Map<String, dynamic> _salesChart = {};
  String _chartPeriod = 'harian';
  int? _selectedBarIndex;

  @override
  void initState() {
    super.initState();
    _loadAllData();
    _promoSyncTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      _loadPromos();
    });
    _promoBannerTimer = Timer.periodic(const Duration(milliseconds: 3500), (_) {
      if (!mounted || _promoBanners.length <= 1) return;
      final next = (_currentPromoIndex + 1) % _promoBanners.length;
      if (_promoPageController.hasClients) {
        _promoPageController.animateToPage(
          next,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      } else {
        setState(() => _currentPromoIndex = next);
      }
    });
  }

  @override
  void dispose() {
    _topProductTimer?.cancel();
    _promoBannerTimer?.cancel();
    _promoSyncTimer?.cancel();
    _promoPageController.dispose();
    super.dispose();
  }

  void _startTopProductCarousel() {
    _topProductTimer?.cancel();
    if (_topProducts.length <= 1) return;
    _topProductTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted || _topProducts.length <= 1) return;
      setState(() {
        _topProductIndex = (_topProductIndex + 1) % _topProducts.length;
      });
    });
  }

  Future<void> _loadAllData() async {
    FcmService.initAndSyncToken();
    await Future.wait([
      _loadDashboard(),
      _loadIncomingOrders(),
      _loadStoreProfile(),
      _loadPromos(),
    ]);
  }

  Future<void> _loadPromos() async {
    try {
      final raw = await ApiService.getPromos();
      if (!mounted || raw.isEmpty) return;
      final urls = raw
          .map((e) => (e is Map ? (e['image'] ?? '').toString().trim() : ''))
          .where((s) => s.isNotEmpty)
          .toList();
      if (urls.isEmpty) return;
      final changed = urls.length != _promoBanners.length ||
          List.generate(urls.length, (i) => urls[i] != _promoBanners[i]).any((b) => b);
      if (changed) {
        setState(() {
          _promoBanners = urls;
          if (_currentPromoIndex >= _promoBanners.length) {
            _currentPromoIndex = 0;
          }
        });
      }
    } catch (_) {}
  }

  Widget _buildPromoBannerImage(String raw) {
    final trimmed = raw.trim();
    Widget fallback() => Container(
          color: const Color(0xFFE2F5EA),
          alignment: Alignment.center,
          child: const Icon(Icons.local_offer_rounded, color: brandGreen, size: 32),
        );
    if (trimmed.startsWith('data:image')) {
      final commaIdx = trimmed.indexOf(',');
      if (commaIdx != -1) {
        try {
          final bytes = base64Decode(trimmed.substring(commaIdx + 1));
          return Image.memory(
            bytes,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) => fallback(),
          );
        } catch (_) {
          return fallback();
        }
      }
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return Image.network(
        trimmed,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback(),
      );
    }
    return Image.asset(
      trimmed,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => fallback(),
    );
  }

  Widget _buildPromoBannerSection() {
    if (_promoBanners.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: AspectRatio(
            aspectRatio: 336 / 106,
            child: PageView.builder(
              controller: _promoPageController,
              itemCount: _promoBanners.length,
              onPageChanged: (index) {
                if (mounted) {
                  setState(() => _currentPromoIndex = index);
                }
              },
              itemBuilder: (context, index) => _buildPromoBannerImage(_promoBanners[index]),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_promoBanners.length, (index) {
            final isActive = index == _currentPromoIndex;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: isActive ? 16 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: isActive ? brandGreen : const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(999),
              ),
            );
          }),
        ),
      ],
    );
  }

  Future<void> _loadDashboard() async {
    try {
      final data = await ApiService.getDashboard();
      if (!mounted) return;
      final topList = (data['top_products'] as List<dynamic>?) ?? [];
      final topThree = topList
          .take(3)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      setState(() {
        _monthlyRevenue = (data['monthly_revenue'] as num?)?.toInt() ??
            (data['total_revenue'] as num?)?.toInt() ??
            0;
        _pendingOrdersCount =
            (data['pending_orders_count'] as num?)?.toInt() ?? 0;
        _topProducts = topThree;
        _topProductIndex = 0;
        _salesChart =
            (data['sales_chart'] as Map<String, dynamic>?) ?? <String, dynamic>{};
      });
      _startTopProductCarousel();
    } catch (_) {}
  }

  Future<void> _loadStoreProfile() async {
    try {
      final me = await ApiService.getMe();
      final user = me['user'] as Map<String, dynamic>?;
      final store = user?['store'] as Map<String, dynamic>?;
      final dbAvatar = (store?['avatar'] ?? user?['avatar'] ?? '').toString();
      final avatar = dbAvatar.isNotEmpty
          ? dbAvatar
          : ApiService.resolveStoreAvatar(store?['name']?.toString());
      if (mounted) {
        setState(() => _storeAvatar = avatar);
      }
    } catch (_) {}
  }

  Future<void> _loadIncomingOrders() async {
    try {
      final raw = await ApiService.getOrders();
      if (!mounted) return;
      final mapped = raw.map<Map<String, dynamic>>((o) {
        final items = (o['items'] as List<dynamic>?) ?? [];
        final firstItem = items.isNotEmpty ? items.first as Map<String, dynamic> : <String, dynamic>{};
        final buyer = (o['buyer'] as Map<String, dynamic>?) ?? <String, dynamic>{};
        final qty = (firstItem['quantity'] as num?)?.toInt() ?? 1;
        final total = (o['total_price'] as num?)?.toInt() ?? 0;
        final status = (o['status'] ?? 'belum_diproses').toString();

        return {
          'id': (o['order_code'] ?? o['id']).toString(),
          'customer': (buyer['name'] ?? 'Pembeli').toString(),
          'item': '${firstItem['product_name'] ?? 'Produk'} (${qty}x)',
          'total': 'Rp$total',
          'time': (o['created_at'] ?? '').toString(),
          'status': status,
        };
      }).toList();

      setState(() {
        _incomingOrders = mapped;
      });
    } catch (_) {
      // Tetap kosong jika belum ada pesanan
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 1. Full-screen MBG ambient radial glow background
          Positioned.fill(
            child: MbgBackground(child: const SizedBox.expand()),
          ),

          // 2. Main foreground view
          Column(
            children: [
              // Top App Bar / Header (only on Beranda)
              if (_currentIndex == 0) _buildTopHeader(),

              // Main Content Area based on tab
              Expanded(
                child: _buildBody(),
              ),
            ],
          ),

          // 3. Pinned Bottom Navigation Bar with Rounded Top & Drop Shadow (Hidden on full-bleed subpages like Semua Produk)
          if (!_hideBottomNav)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildBottomNav(),
            ),
        ],
      ),
    );
  }

  /// Top App Bar matching the design: Full bleed to top status bar, rounded bottom corners & drop shadow
  Widget _buildTopHeader() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
        boxShadow: [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.20),
            blurRadius: 6,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(
            left: 18.0,
            right: 18.0,
            top: 10.0,
            bottom: 14.0,
          ),
          child: Row(
            children: [
              // Logo MBG Shopping Cart
              Image.asset(
                'assets/images/logo.png',
                height: 38,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.shopping_cart,
                  color: brandGreen,
                  size: 32,
                ),
              ),
              const SizedBox(width: 10),

              // Title & Subtitle
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Text(
                    'My Big Grocery Seller',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF01A852),
                      height: 1.1,
                      letterSpacing: -0.2,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Beranda',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF5AB688),
                      height: 1.1,
                    ),
                  ),
                ],
              ),
              const Spacer(),

              // Profile Avatar with border matching Figma
              GestureDetector(
                onTap: _navigateToProfile,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color.fromRGBO(0, 0, 0, 0.15),
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                    color: Color(0xFFE5E7EB),
                  ),
                  child: ClipOval(child: _buildHeaderAvatar()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Body switcher based on active bottom navigation tab
  Widget _buildBody() {
    switch (_currentIndex) {
      case 0:
        return _buildBerandaTab();
      case 1:
        return PenjualNotificationScreen(
          onBack: () {
            setState(() {
              _currentIndex = 0;
            });
          },
        );
      case 2:
        return PenjualProdukMenuScreen(
          onBack: () {
            setState(() {
              _hideBottomNav = false;
              _currentIndex = 0;
            });
          },
          onToggleBottomNav: (show) {
            setState(() {
              _hideBottomNav = !show;
            });
          },
        );
      case 3:
        return PenjualChatScreen(
          onBack: () {
            setState(() {
              _currentIndex = 0;
            });
          },
        );
      default:
        return _buildBerandaTab();
    }
  }

  String _formatRupiah(int amount) {
    final abs = amount.abs();
    final str = abs.toString();
    final buffer = StringBuffer();
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      buffer.write(str[i]);
      count++;
      if (count % 3 == 0 && i != 0) {
        buffer.write('.');
      }
    }
    final formatted = buffer.toString().split('').reversed.join();
    return amount < 0 ? '-Rp$formatted' : 'Rp$formatted';
  }

  String _formatCompactRupiah(int amount) {
    if (amount >= 1000000) {
      final m = amount / 1000000.0;
      return 'Rp${m.toStringAsFixed(m == m.roundToDouble() ? 0 : 2)}M';
    }
    if (amount >= 1000) {
      final rb = (amount / 1000.0).round();
      return 'Rp${rb}rb';
    }
    return 'Rp$amount';
  }

  /// Beranda Tab - Matches Figma node 173:57 ("beranda penjual")
  Widget _buildBerandaTab() {
    return RefreshIndicator(
      color: brandGreen,
      onRefresh: _loadAllData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(17, 24, 17, 100),
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 0. Banner Promo Realtime (Dari Web Admin)
            _buildPromoBannerSection(),
            const SizedBox(height: 16),

            // 1. Total Pendapatan Card (Green Gradient + Money Pattern)
            _buildTotalPendapatanCard(),
            const SizedBox(height: 18),

            // 2. Row: Pesanan Masuk & Produk Terlaris
            Row(
              children: [
                Expanded(child: _buildPesananMasukCard()),
                const SizedBox(width: 13),
                Expanded(child: _buildProdukTerlarisCard()),
              ],
            ),
            const SizedBox(height: 20),

            // 3. Grafik Penjualan Card (Harian / Bulanan / Tahunan)
            _buildGrafikPenjualanCard(),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  /// Card 1: Total Pendapatan (Green gradient + money pattern + gold Lihat button)
  Widget _buildTotalPendapatanCard() {
    final mainAmount = _formatRupiah(_monthlyRevenue);

    return GestureDetector(
      onTap: _showTotalPendapatanSheet,
      child: Container(
        height: 121,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: const LinearGradient(
            begin: Alignment.centerRight,
            end: Alignment.centerLeft,
            colors: [
              Color(0xAB16A34A),
              Color(0xAB15803D),
            ],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x40000000),
              blurRadius: 4,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Stack(
            children: [
              // Decorative money/coin pattern on the right
              Positioned(
                right: -6,
                top: 10,
                bottom: -14,
                child: ColorFiltered(
                  colorFilter: ColorFilter.mode(
                    Colors.white.withValues(alpha: 0.16),
                    BlendMode.srcIn,
                  ),
                  child: Image.asset(
                    'assets/images/money_pattern.png',
                    width: 112,
                    fit: BoxFit.contain,
                  ),
                ),
              ),

              // Card Content
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 11, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          'Total Pendapatan',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            height: 1.1,
                          ),
                        ),
                        GestureDetector(
                          onTap: _showTotalPendapatanSheet,
                          child: Container(
                            width: 70,
                            height: 25,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFFD49B3F),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.white, width: 1),
                            ),
                            child: Text(
                              'Lihat',
                              style: GoogleFonts.plusJakartaSans(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Nominal
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: '$mainAmount,',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 33,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                height: 1.05,
                              ),
                            ),
                            TextSpan(
                              text: '00',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                height: 1.05,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    Text(
                      'Bulan ini',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Card 2 (Left): Pesanan Masuk
  Widget _buildPesananMasukCard() {
    final count = _pendingOrdersCount > 0 || _incomingOrders.isEmpty
        ? _pendingOrdersCount
        : _incomingOrders.length;

    return GestureDetector(
      onTap: _showPesananMasukSheet,
      child: Container(
        height: 108,
        padding: const EdgeInsets.fromLTRB(10, 7, 10, 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xC79FC89F),
              Color(0xC775B175),
            ],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x40000000),
              blurRadius: 4,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Pesanan Masuk',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            Text(
              '$count',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 42,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                height: 0.95,
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'Pesanan',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                Container(
                  width: 52,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0AA54),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 1),
                  ),
                  child: Text(
                    'Lihat',
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _resolveTopProductImage(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    if (raw.startsWith('data:image')) return raw;
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    if (raw.startsWith('assets/')) return raw;
    if (raw.startsWith('/storage/') || raw.startsWith('storage/')) {
      final host = ApiService.baseUrl.replaceFirst(RegExp(r'/api/?$'), '');
      return raw.startsWith('/') ? '$host$raw' : '$host/$raw';
    }
    return 'assets/images/$raw';
  }

  /// Card 3 (Right): Produk Terlaris (Auto-rotate Top 3 every 2s with fade)
  Widget _buildProdukTerlarisCard() {
    final activeProduct = _topProducts.isNotEmpty
        ? _topProducts[_topProductIndex % _topProducts.length]
        : null;
    final rawImg = activeProduct?['image']?.toString();
    final resolvedImg = _resolveTopProductImage(rawImg);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const ProdukTerlarisScreen(),
          ),
        );
      },
      child: Container(
        height: 108,
        padding: const EdgeInsets.fromLTRB(10, 7, 10, 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xC79FC89F),
              Color(0xC775B175),
            ],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x40000000),
              blurRadius: 4,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Produk Terlaris',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 71,
                  height: 58,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF285912), width: 1),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 500),
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: child,
                      ),
                      child: SizedBox.expand(
                        key: ValueKey('top_${_topProductIndex}_${resolvedImg.hashCode}'),
                        child: _buildTopProductImage(resolvedImg),
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 52,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0AA54),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 1),
                  ),
                  child: Text(
                    'Lihat',
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Card 4: Grafik Penjualan (Figma 1716:175)
  Widget _buildGrafikPenjualanCard() {
    final periodData =
        (_salesChart[_chartPeriod] as Map<String, dynamic>?) ?? {};
    final rawBars = (periodData['bars'] as List<dynamic>?) ?? [];
    final bars = rawBars
        .map((b) => Map<String, dynamic>.from(b as Map))
        .toList();

    final totalAmount = (periodData['total'] as num?)?.toInt() ?? 0;
    final avgAmount = (periodData['avg'] as num?)?.toInt() ?? 0;
    final unit = (periodData['unit'] ?? 'hari').toString();
    final subtitle = (periodData['subtitle'] ??
            (_chartPeriod == 'harian'
                ? 'Total Penjualan Minggu Ini'
                : _chartPeriod == 'bulanan'
                    ? 'Total Penjualan 7 Bulan Terakhir'
                    : 'Total Penjualan 5 Tahun Terakhir'))
        .toString();
    final peakLabel = (periodData['peak_label'] ?? '-').toString();
    final peakOrders = (periodData['peak_orders'] as num?)?.toInt() ?? 0;
    final growthPct = (periodData['growth_pct'] as num?)?.toDouble() ?? 0.0;
    final isPositive = growthPct >= 0;

    int maxAmount = 0;
    int autoPeakIdx = 0;
    for (int i = 0; i < bars.length; i++) {
      final amt = (bars[i]['amount'] as num?)?.toInt() ?? 0;
      if (amt > maxAmount) {
        maxAmount = amt;
        autoPeakIdx = i;
      }
    }
    final activeIdx = (_selectedBarIndex != null &&
            _selectedBarIndex! >= 0 &&
            _selectedBarIndex! < bars.length)
        ? _selectedBarIndex!
        : autoPeakIdx;

    return Container(
      padding: const EdgeInsets.fromLTRB(17, 16, 17, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2EBE6), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header + Growth Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Grafik Penjualan',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF1B2E24),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: isPositive
                      ? const Color(0xFFE8F7EE)
                      : const Color(0xFFFEECEC),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${isPositive ? '+' : ''}${growthPct.toStringAsFixed(1)}% ${isPositive ? '↑' : '↓'}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isPositive ? brandGreen : const Color(0xFFD92D20),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Period Tabs: Harian | Bulanan | Tahunan
          Container(
            height: 36,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFEDF3EF),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                _buildChartTab('harian', 'Harian'),
                _buildChartTab('bulanan', 'Bulanan'),
                _buildChartTab('tahunan', 'Tahunan'),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Total & Subtitle
          Text(
            _formatRupiah(totalAmount),
            style: GoogleFonts.plusJakartaSans(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1B2E24),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF73877B),
            ),
          ),
          const SizedBox(height: 22),

          // Bar Chart
          if (bars.isEmpty)
            SizedBox(
              height: 135,
              child: Center(
                child: Text(
                  'Belum ada data penjualan',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: const Color(0xFF73877B),
                  ),
                ),
              ),
            )
          else
            SizedBox(
              height: 150,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(bars.length, (i) {
                  final bar = bars[i];
                  final amt = (bar['amount'] as num?)?.toInt() ?? 0;
                  final label = (bar['label'] ?? '').toString();
                  final isHighlighted = i == activeIdx;
                  final ratio = maxAmount > 0 ? (amt / maxAmount) : 0.0;
                  final barHeight = amt > 0 ? (18.0 + ratio * 92.0) : 6.0;

                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedBarIndex = i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (isHighlighted && amt > 0)
                            Container(
                              margin: const EdgeInsets.only(bottom: 4),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1B2E24),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  _formatCompactRupiah(amt),
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            )
                          else
                            const SizedBox(height: 19),
                          Stack(
                            alignment: Alignment.bottomCenter,
                            children: [
                              Container(
                                width: 24,
                                height: 110,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEDF3EF),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 280),
                                width: 24,
                                height: barHeight,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6),
                                  gradient: isHighlighted
                                      ? const LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Color(0xFF01A852),
                                            Color(0xFF3CD07A),
                                          ],
                                        )
                                      : null,
                                  color: isHighlighted
                                      ? null
                                      : const Color(0xFFA0D7B9),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            label,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              fontWeight: isHighlighted
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isHighlighted
                                  ? const Color(0xFF1B2E24)
                                  : const Color(0xFF73877B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),

          const SizedBox(height: 14),
          const Divider(color: Color(0xFFEDF3EF), height: 1),
          const SizedBox(height: 12),

          // Footer Stats
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Rata-rata: ${_formatCompactRupiah(avgAmount)}/$unit',
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF73877B),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Teramai: $peakLabel ($peakOrders order)',
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: brandGreen,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChartTab(String key, String label) {
    final isSelected = _chartPeriod == key;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _chartPeriod = key;
            _selectedBarIndex = null;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? brandGreen : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            boxShadow: isSelected
                ? const [
                    BoxShadow(
                      color: Color(0x4D01A852),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
              color: isSelected ? Colors.white : const Color(0xFF73877B),
            ),
          ),
        ),
      ),
    );
  }

  /// Bottom Navigation Bar with 4 items matching pembeli_mbg pattern exactly
  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.18),
            blurRadius: 6,
            offset: Offset(0, -3),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            // 1. Beranda (Home)
            _buildNavItem(
              index: 0,
              iconWidget: Icon(
                Icons.home_outlined,
                size: 38,
                color: _currentIndex == 0 ? brandGreen : const Color(0xFF8E8E93),
              ),
              tooltip: 'Beranda',
            ),

            // 2. Notifikasi (Bell)
            _buildNavItem(
              index: 1,
              iconWidget: Icon(
                Icons.notifications_none_outlined,
                size: 36,
                color: _currentIndex == 1 ? brandGreen : const Color(0xFF8E8E93),
              ),
              tooltip: 'Notifikasi',
            ),

            // 3. Kelola Produk (Box Icon from asset)
            _buildNavItem(
              index: 2,
              iconWidget: Image.asset(
                'assets/images/nav_box.png',
                width: 35,
                height: 35,
                color: _currentIndex == 2 ? brandGreen : const Color(0xFF8E8E93),
                errorBuilder: (_, __, ___) => Icon(
                  Icons.inventory_2_outlined,
                  size: 35,
                  color: _currentIndex == 2 ? brandGreen : const Color(0xFF8E8E93),
                ),
              ),
              tooltip: 'Produk',
            ),

            // 4. Chat (Speech bubble with lines from Figma)
            _buildNavItem(
              index: 3,
              iconWidget: Image.asset(
                'assets/images/nav_chat.png',
                width: 35,
                height: 33,
                color: _currentIndex == 3 ? brandGreen : const Color(0xFF8E8E93),
                errorBuilder: (_, __, ___) => Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 35,
                  color: _currentIndex == 3 ? brandGreen : const Color(0xFF8E8E93),
                ),
              ),
              tooltip: 'Pesan',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required Widget iconWidget,
    required String tooltip,
  }) {
    final isSelected = _currentIndex == index;
    return InkWell(
      onTap: () {
        setState(() {
          _currentIndex = index;
          _hideBottomNav = false;
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: AnimatedScale(
          scale: isSelected ? 1.08 : 1.0,
          duration: const Duration(milliseconds: 180),
          child: iconWidget,
        ),
      ),
    );
  }

  // --- SECONDARY TABS ---





  // --- MODAL BOTTOM SHEETS FOR INTERACTIVE CARDS ---

  /// Navigate to Total Pendapatan Screen
  void _showTotalPendapatanSheet() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const TotalPendapatanScreen(),
      ),
    );
  }

  /// Navigate to full Pesanan Masuk Page
  void _showPesananMasukSheet() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const PesananMasukScreen(),
      ),
    );
  }


  Widget _buildTopProductImage(String raw) {
    final img = raw.trim();
    const fallback = Icon(
      Icons.shopping_bag_outlined,
      color: Color(0xFF285912),
    );
    if (img.startsWith('data:image')) {
      final idx = img.indexOf('base64,');
      if (idx != -1) {
        try {
          return Image.memory(
            base64Decode(img.substring(idx + 7)),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => fallback,
          );
        } catch (_) {}
      }
    } else if (img.startsWith('http://') || img.startsWith('https://')) {
      return Image.network(
        img,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      );
    } else if (img.startsWith('assets/')) {
      return Image.asset(
        img,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      );
    }
    return fallback;
  }

  Widget _buildHeaderAvatar() {
    final av = _storeAvatar;
    if (av != null && av.startsWith('data:image')) {
      final idx = av.indexOf('base64,');
      if (idx != -1) {
        try {
          return Image.memory(
            base64Decode(av.substring(idx + 7)),
            width: 40,
            height: 40,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Icon(Icons.storefront, color: Color(0xFF9CA3AF), size: 22),
          );
        } catch (_) {}
      }
    }
    if (av != null && (av.startsWith('http://') || av.startsWith('https://'))) {
      return Image.network(
        av,
        width: 40,
        height: 40,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.storefront, color: Color(0xFF9CA3AF), size: 22),
      );
    }
    if (av != null && av.isNotEmpty) {
      return Image.asset(
        av,
        width: 40,
        height: 40,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.storefront, color: Color(0xFF9CA3AF), size: 22),
      );
    }
    return const Icon(Icons.storefront, color: Color(0xFF9CA3AF), size: 22);
  }

  /// Navigasi ke Halaman Profil Penjual
  Future<void> _navigateToProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PenjualProfileScreen(
          onLogout: widget.onLogout,
        ),
      ),
    );
    _loadStoreProfile();
  }


}
