import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import '../widgets/mbg_background.dart';
import '../widgets/penjual_capsule_header.dart';
import 'dompet_seller_screen.dart';
import 'riwayat_penarikan_dana_screen.dart';

class TotalPendapatanScreen extends StatefulWidget {
  const TotalPendapatanScreen({super.key});

  @override
  State<TotalPendapatanScreen> createState() => _TotalPendapatanScreenState();
}

class _TotalPendapatanScreenState extends State<TotalPendapatanScreen> {
  static const List<String> _monthNames = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _monthShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  String _period = 'harian'; // 'harian' | 'bulanan' | 'tahunan'
  DateTime _selectedDate = DateTime.now();
  int _selectedMonth = DateTime.now().month; // 1..12
  int _selectedYear = DateTime.now().year;
  bool _showMonthPicker = false;

  bool _isLoading = true;
  int _walletBalance = 0;
  int _revenueAmount = 0;
  int _completedOrdersCount = 0;
  int _totalWithdrawn = 0;
  int _withdrawalCount = 0;
  int _processingAmount = 0;
  int _activeOrdersCount = 0;

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  Future<void> _loadSummary() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final dateStr =
          '${_selectedDate.year.toString().padLeft(4, '0')}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';
      final data = await ApiService.getRevenueSummary(
        period: _period,
        date: dateStr,
        month: _selectedMonth,
        year: _selectedYear,
      );
      if (!mounted) return;
      setState(() {
        _walletBalance = (data['wallet_balance'] as num?)?.toInt() ?? 0;
        _revenueAmount = (data['amount'] as num?)?.toInt() ?? 0;
        _completedOrdersCount =
            (data['completed_orders_count'] as num?)?.toInt() ?? 0;
        _totalWithdrawn = (data['total_withdrawn'] as num?)?.toInt() ?? 0;
        _withdrawalCount = (data['withdrawal_count'] as num?)?.toInt() ?? 0;
        _processingAmount = (data['processing_amount'] as num?)?.toInt() ?? 0;
        _activeOrdersCount =
            (data['active_orders_count'] as num?)?.toInt() ?? 0;
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _formatRupiah(int amount, {bool withSpace = false}) {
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
    final prefix = withSpace ? 'Rp ' : 'Rp';
    return amount < 0 ? '-$prefix$formatted' : '$prefix$formatted';
  }

  String get _filterLabel {
    if (_period == 'harian') {
      return '${_selectedDate.day} ${_monthNames[_selectedDate.month - 1]} ${_selectedDate.year}';
    }
    if (_period == 'bulanan') {
      return '${_monthNames[_selectedMonth - 1]} $_selectedYear';
    }
    return '$_selectedYear';
  }

  Future<void> _onTapFilterPill() async {
    if (_period == 'harian') {
      final picked = await showDatePicker(
        context: context,
        initialDate: _selectedDate,
        firstDate: DateTime(2022),
        lastDate: DateTime(2030),
        builder: (context, child) {
          return Theme(
            data: Theme.of(context).copyWith(
              colorScheme: const ColorScheme.light(
                primary: Color(0xFF15803D),
                onPrimary: Colors.white,
                onSurface: Color(0xFF1B2E24),
              ),
            ),
            child: child!,
          );
        },
      );
      if (picked != null) {
        setState(() {
          _selectedDate = picked;
          _showMonthPicker = false;
        });
        await _loadSummary();
      }
    } else {
      setState(() => _showMonthPicker = !_showMonthPicker);
    }
  }

  @override
  Widget build(BuildContext context) {
    final years = [
      DateTime.now().year - 2,
      DateTime.now().year - 1,
      DateTime.now().year,
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          const Positioned.fill(
            child: MbgBackground(child: SizedBox.expand()),
          ),
          SafeArea(
            child: Column(
              children: [
                PenjualCapsuleHeader(
                  title: 'Total Pendapatan',
                  onBack: () => Navigator.pop(context),
                ),
                Expanded(
                  child: RefreshIndicator(
                    color: const Color(0xFF15803D),
                    onRefresh: _loadSummary,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(21, 14, 21, 28),
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. Saldo Dompet Seller Card
                          _buildSaldoDompetCard(),
                          const SizedBox(height: 22),

                          // 2. Section Title
                          Text(
                            'Ringkasan Pendapatan',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF12B76A),
                            ),
                          ),
                          const SizedBox(height: 8),

                          // 3. Ringkasan Pendapatan Card (+ inline Month/Year popover)
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              _buildRingkasanCard(),
                              if (_showMonthPicker)
                                Positioned(
                                  top: 100,
                                  left: 20,
                                  child: _buildInlineMonthYearPicker(years),
                                ),
                            ],
                          ),
                          const SizedBox(height: 22),

                          // 4. Bottom 2 Cards: Total ditarik & Dana diproses
                          Row(
                            children: [
                              Expanded(child: _buildTotalDitarikCard()),
                              const SizedBox(width: 13),
                              Expanded(child: _buildDanaDiprosesCard()),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Card 1: Saldo Dompet Seller (Figma 1775:2074)
  Widget _buildSaldoDompetCard() {
    return Container(
      height: 118,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: const LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: [
            Color(0x7316A34A),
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
            // Decorative Wallet Icon (top-right, rotated -8.28 deg)
            Positioned(
              right: 8,
              top: -8,
              child: Transform.rotate(
                angle: -0.1445,
                child: ColorFiltered(
                  colorFilter: ColorFilter.mode(
                    Colors.white.withValues(alpha: 0.16),
                    BlendMode.srcIn,
                  ),
                  child: Image.asset(
                    'assets/images/wallet_icon.png',
                    width: 92,
                    height: 92,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 10, 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Saldo Dompet Seller',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: '${_formatRupiah(_walletBalance)},',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          TextSpan(
                            text: '00',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Saldo siap ditarik',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          color: Colors.white,
                        ),
                      ),
                      GestureDetector(
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const DompetSellerScreen(),
                            ),
                          );
                          _loadSummary();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD49B3F),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white, width: 1),
                          ),
                          child: Text(
                            'Tarik Dana',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Card 2: Ringkasan Pendapatan (Figma 1775:2083)
  Widget _buildRingkasanCard() {
    return Container(
      height: 218,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0x8512B76A), width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            // Decorative money/coin pattern on the right
            Positioned(
              right: -10,
              top: 52,
              bottom: -10,
              child: ColorFiltered(
                colorFilter: ColorFilter.mode(
                  const Color(0xFF16A34A).withValues(alpha: 0.14),
                  BlendMode.srcIn,
                ),
                child: Image.asset(
                  'assets/images/money_pattern.png',
                  width: 135,
                  fit: BoxFit.contain,
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(14, 18, 14, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tab Filter Periode (Harian | Bulanan | Tahunan)
                  Container(
                    height: 36,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDF3EF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        _buildPeriodTab('harian', 'Harian'),
                        _buildPeriodTab('bulanan', 'Bulanan'),
                        _buildPeriodTab('tahunan', 'Tahunan'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Date/Month/Year Selector Pill
                  GestureDetector(
                    onTap: _onTapFilterPill,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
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
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _filterLabel,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.expand_circle_down_outlined,
                            color: Colors.white,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),

                  // Big Gradient Revenue Amount
                  if (_isLoading)
                    const SizedBox(
                      height: 44,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Color(0xFF15803D),
                        ),
                      ),
                    )
                  else
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          begin: Alignment.centerRight,
                          end: Alignment.centerLeft,
                          colors: [
                            Color(0xAB16A34A),
                            Color(0xAB15803D),
                          ],
                        ).createShader(bounds),
                        child: RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: '${_formatRupiah(_revenueAmount)},',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 38,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  height: 1.05,
                                ),
                              ),
                              TextSpan(
                                text: '00',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  height: 1.05,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  const SizedBox(height: 6),
                  Text(
                    '$_completedOrdersCount pesanan selesai',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF285912),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodTab(String key, String label) {
    final isSelected = _period == key;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _period = key;
            _showMonthPicker = false;
          });
          _loadSummary();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFD49B3F) : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            boxShadow: isSelected
                ? const [
                    BoxShadow(
                      color: Color(0x45E0AA54),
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

  /// Inline Month & Year Picker Popover matching Figma 1775:3150
  Widget _buildInlineMonthYearPicker(List<int> years) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 224,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0x8C12B76A), width: 1),
          boxShadow: const [
            BoxShadow(
              color: Color(0x24000000),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Year Tabs
            Container(
              height: 22,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: const Color(0xFFEDF3EF),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Row(
                children: years.map((y) {
                  final active = y == _selectedYear;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _selectedYear = y);
                        if (_period == 'tahunan') {
                          setState(() => _showMonthPicker = false);
                          _loadSummary();
                        }
                      },
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: active
                              ? const Color(0xFFE0AA54)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Text(
                          '$y',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: active
                                ? Colors.white
                                : const Color(0xFF73877B),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            if (_period == 'bulanan') ...[
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 12,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 6,
                  childAspectRatio: 2.1,
                ),
                itemBuilder: (context, idx) {
                  final m = idx + 1;
                  final active = m == _selectedMonth;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedMonth = m;
                        _showMonthPicker = false;
                      });
                      _loadSummary();
                    },
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: active
                            ? const Color(0x3812B76A)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(7.5),
                      ),
                      child: Text(
                        _monthShort[idx],
                        style: GoogleFonts.inter(
                          fontSize: 10.5,
                          fontWeight:
                              active ? FontWeight.w700 : FontWeight.w400,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Bottom-Left Card: Total ditarik (Figma 1775:2108)
  Widget _buildTotalDitarikCard() {
    return Container(
      height: 92,
      padding: const EdgeInsets.fromLTRB(9, 6, 8, 8),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Total ditarik',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '${_formatRupiah(_totalWithdrawn)},00',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  '${_withdrawalCount}x Penarikan',
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const RiwayatPenarikanDanaScreen(),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD49B3F),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 1),
                  ),
                  child: Text(
                    'Lihat',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Bottom-Right Card: Dana diproses (Figma 1775:2115)
  Widget _buildDanaDiprosesCard() {
    return Container(
      height: 92,
      padding: const EdgeInsets.fromLTRB(9, 6, 8, 8),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Dana diproses',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '${_formatRupiah(_processingAmount, withSpace: true)},00',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          Text(
            '$_activeOrdersCount Pesanan aktif',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
