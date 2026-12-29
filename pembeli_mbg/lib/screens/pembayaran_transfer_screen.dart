import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import '../services/cart_service.dart';
import '../services/order_service.dart';
import 'pesanan_selesai_screen.dart';

enum TransferType { bank, eWallet }

class TransferOption {
  final String id;
  final String name;
  final String subName;
  final TransferType type;
  final String accountNumber;
  final String accountHolder;
  final Color brandColor;
  final IconData icon;

  const TransferOption({
    required this.id,
    required this.name,
    required this.subName,
    required this.type,
    required this.accountNumber,
    required this.accountHolder,
    required this.brandColor,
    required this.icon,
  });
}

class PembayaranTransferScreen extends StatefulWidget {
  final int totalPayment;
  final TransferOption option;
  final String storeName;
  final String productTitle;
  final String productImage;
  final int unitPrice;
  final int quantity;
  final int? orderId;

  const PembayaranTransferScreen({
    super.key,
    required this.totalPayment,
    required this.option,
    this.storeName = 'Toko Daging Mas Rusdi',
    this.productTitle = 'Daging Sapi Wagyu A5 250gr',
    this.productImage = 'assets/images/product_wagyu.png',
    this.unitPrice = 289900,
    this.quantity = 1,
    this.orderId,
  });

  @override
  State<PembayaranTransferScreen> createState() => _PembayaranTransferScreenState();
}

class _PembayaranTransferScreenState extends State<PembayaranTransferScreen> {
  static const brandGreen = Color(0xFF01A852);
  static const dropShadow = BoxShadow(
    color: Color.fromRGBO(0, 0, 0, 0.25),
    offset: Offset(0, 4),
    blurRadius: 4.0,
  );

  late int _remainingSeconds;
  Timer? _countdownTimer;
  Timer? _pollTimer;
  bool _isVerifying = false;
  bool _isChargingVa = false;
  String? _midtransVaNumber;
  String? _midtransBank;
  String? _midtransQrUrl;
  String? _midtransPaymentType;
  int _selectedInstructionTab = 0;

  String get _displayBankName {
    if (_midtransQrUrl != null && _midtransQrUrl!.isNotEmpty) {
      return widget.option.name;
    }
    final b = (_midtransBank ?? '').toLowerCase();
    return switch (b) {
      'bca' => 'BCA Virtual Account',
      'bni' => 'BNI Virtual Account',
      'bri' => 'BRI Virtual Account',
      'permata' => 'Permata Virtual Account',
      'cimb' => 'CIMB Niaga Virtual Account',
      'bsi' => 'BSI Virtual Account',
      _ => widget.option.name,
    };
  }

  String get _displaySubName {
    if (_midtransQrUrl != null && _midtransQrUrl!.isNotEmpty) {
      final pType = (_midtransPaymentType ?? 'qris').toUpperCase();
      return 'E-Wallet Midtrans ($pType)';
    }
    final b = (_midtransBank ?? '').toLowerCase();
    if (b.isNotEmpty && b != widget.option.id.toLowerCase()) {
      return 'Dialihkan ke $_displayBankName (Sandbox Midtrans)';
    }
    return widget.option.subName;
  }

  @override
  void initState() {
    super.initState();
    // 24 jam countdown = 86399 detik
    _remainingSeconds = 86399;
    _startTimer();
    _initMidtransVa();
  }

  Future<void> _initMidtransVa() async {
    if (widget.orderId == null) return;
    setState(() => _isChargingVa = true);
    try {
      final res = await ApiService.chargeMidtrans(
        widget.orderId!,
        channel: widget.option.id,
      );
      if (!mounted) return;
      if (res['paid'] == true) {
        await _onPaymentConfirmed();
        return;
      }
      final mid = res['midtrans'] as Map<String, dynamic>?;
      setState(() {
        _midtransVaNumber = mid?['va_number']?.toString();
        _midtransBank = mid?['bank']?.toString();
        _midtransQrUrl = mid?['qr_url']?.toString();
        _midtransPaymentType = mid?['payment_type']?.toString();
        _isChargingVa = false;
      });
      _pollTimer?.cancel();
      _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
        if (widget.orderId == null || !mounted) return;
        try {
          final statusRes = await ApiService.checkMidtransStatus(widget.orderId!);
          if (statusRes['paid'] == true && mounted) {
            _pollTimer?.cancel();
            await _onPaymentConfirmed();
          }
        } catch (_) {}
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isChargingVa = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.redAccent,
            content: Text('Midtrans VA gagal: ${e.toString().replaceFirst('Exception: ', '')}'),
          ),
        );
      }
    }
  }

  Future<void> _onPaymentConfirmed() async {
    _pollTimer?.cancel();
    await OrderService.instance.syncFromApi();
    CartService.instance.clearCart();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const PesananSelesaiScreen(isCod: false),
      ),
    );
  }

  void _startTimer() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        if (mounted) {
          setState(() {
            _remainingSeconds--;
          });
        }
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _pollTimer?.cancel();
    super.dispose();
  }

  String _formatTimer(int totalSecs) {
    final hours = (totalSecs ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((totalSecs % 3600) ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSecs % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  String _formatRupiah(int price) {
    final priceStr = price.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < priceStr.length; i++) {
      if (i > 0 && (priceStr.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(priceStr[i]);
    }
    return 'Rp${buffer.toString()}';
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    _showTopToast('$label berhasil disalin ke clipboard!');
  }

  void _showTopToast(String message) {
    final overlay = Overlay.of(context);
    late OverlayEntry entry;

    entry = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.of(context).padding.top + 16,
        left: 20,
        right: 20,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(10),
              boxShadow: const [dropShadow],
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Color(0xFF4ADE80), size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);
    Future.delayed(const Duration(seconds: 2), () {
      entry.remove();
    });
  }

  Future<void> _openMidtransSimulator() async {
    final copyVal = (_midtransQrUrl != null && _midtransQrUrl!.isNotEmpty)
        ? _midtransQrUrl!
        : (_midtransVaNumber ?? widget.option.accountNumber).replaceAll(' ', '').replaceAll('-', '');
    await Clipboard.setData(ClipboardData(text: copyVal));
    if (mounted) {
      final label = (_midtransQrUrl != null && _midtransQrUrl!.isNotEmpty)
          ? 'URL QR'
          : 'Nomor VA';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: brandGreen,
          duration: const Duration(seconds: 2),
          content: Text('$label disalin! Membuka Web Midtrans...'),
        ),
      );
    }
    final uri = Uri.parse('https://simulator.sandbox.midtrans.com');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _handleConfirmPayment() async {
    if (_isVerifying) return;
    setState(() {
      _isVerifying = true;
    });

    if (widget.orderId != null) {
      try {
        final res = await ApiService.checkMidtransStatus(widget.orderId!);
        if (!mounted) return;
        setState(() => _isVerifying = false);
        if (res['paid'] == true) {
          await _onPaymentConfirmed();
          return;
        }
        final vaShown = _midtransVaNumber ?? widget.option.accountNumber;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFFEA580C),
            duration: const Duration(seconds: 4),
            content: Text(
              'Status Midtrans: ${res['transaction_status'] ?? 'pending'}. Silakan bayar VA $vaShown di simulator.sandbox.midtrans.com',
            ),
          ),
        );
      } catch (e) {
        if (!mounted) return;
        setState(() => _isVerifying = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.redAccent,
            content: Text('Gagal cek status Midtrans: ${e.toString().replaceFirst('Exception: ', '')}'),
          ),
        );
      }
      return;
    }

    // Fallback jika offline/tanpa orderId
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      setState(() {
        _isVerifying = false;
      });
      OrderService.instance.markOrderAsPaid(widget.productTitle, orderId: widget.orderId);
      CartService.instance.clearCart();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const PesananSelesaiScreen(isCod: false),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final opt = widget.option;
    final isBank = opt.type == TransferType.bank;

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.black12,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: Text(
          isBank ? 'Transfer Bank' : 'Transfer E-Wallet',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
          ),
        ),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Card Batas Waktu Pembayaran (Countdown)
                _buildCountdownCard(),

                const SizedBox(height: 14),

                // 2. Card Nomor Rekening / Virtual Account / Akun E-Wallet
                _buildDestinationCard(opt),

                const SizedBox(height: 14),

                // 3. Card Total Pembayaran
                _buildTotalPaymentCard(),

                const SizedBox(height: 14),

                // 4. Card Petunjuk / Cara Pembayaran
                _buildInstructionsCard(opt),
              ],
            ),
          ),

          // Pinned Bottom Button: "Saya Sudah Bayar" & "Cek Status"
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildBottomActionBar(),
          ),

          // Loading Overlay saat Verifikasi Pembayaran
          if (_isVerifying)
            Container(
              color: Colors.black.withValues(alpha: 0.5),
              alignment: Alignment.center,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [dropShadow],
                ),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      color: brandGreen,
                      strokeWidth: 3.5,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Memverifikasi Pembayaran...',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Mohon tunggu sebentar',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // 1. Card Batas Waktu Pembayaran
  Widget _buildCountdownCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFFEDD5), width: 1.2),
        boxShadow: const [dropShadow],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF97316).withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.timer_outlined, color: Color(0xFFEA580C), size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Selesaikan Pembayaran Dalam',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF7C2D12),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _formatTimer(_remainingSeconds),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFC2410C),
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Jatuh Tempo',
                style: TextStyle(fontSize: 11, color: Color(0xFF9A3412)),
              ),
              Text(
                '24 Jam',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF7C2D12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 2. Card Nomor Rekening / Akun
  Widget _buildDestinationCard(TransferOption opt) {
    final isBank = opt.type == TransferType.bank;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [dropShadow],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Bank / E-Wallet
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: opt.brandColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(opt.icon, color: opt.brandColor, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _displayBankName,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    Text(
                      _displaySubName,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Dicek Otomatis',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: brandGreen,
                  ),
                ),
              ),
            ],
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(color: Color(0xFFF1F5F9), thickness: 1.2),
          ),

          if (_midtransQrUrl != null && _midtransQrUrl!.isNotEmpty) ...[
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  _midtransQrUrl!,
                  width: 180,
                  height: 180,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.qr_code_2_rounded,
                    size: 160,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _midtransPaymentType == 'gopay'
                  ? 'URL QR GoPay Midtrans (simulator.sandbox.midtrans.com → menu GoPay)'
                  : 'URL QRIS E-Wallet Midtrans (simulator.sandbox.midtrans.com → menu QRIS)',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      _midtransQrUrl!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _copyToClipboard(_midtransQrUrl!, 'URL QR E-Wallet'),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFA7F3D0), width: 1),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.copy_rounded, size: 14, color: brandGreen),
                        SizedBox(width: 5),
                        Text(
                          'Salin',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: brandGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            // Label Nomor
            Text(
              _midtransBank != null
                  ? 'Virtual Account Midtrans (${_midtransBank!.toUpperCase()})'
                  : (isBank ? 'Nomor Rekening / Virtual Account' : 'Nomor Akun / Handphone E-Wallet'),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 6),

            // Nomor & Tombol Salin
            Row(
              children: [
                Expanded(
                  child: _isChargingVa
                      ? const Align(
                          alignment: Alignment.centerLeft,
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: brandGreen),
                          ),
                        )
                      : Text(
                          _midtransVaNumber ?? opt.accountNumber,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                ),
                GestureDetector(
                  onTap: () => _copyToClipboard(
                    (_midtransVaNumber ?? opt.accountNumber).replaceAll(' ', '').replaceAll('-', ''),
                    'Nomor rekening',
                  ),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFA7F3D0), width: 1),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.copy_rounded, size: 14, color: brandGreen),
                        SizedBox(width: 5),
                        Text(
                          'Salin',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: brandGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 12),

          // Penerima
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Atas Nama:',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748B),
                ),
              ),
              Text(
                opt.accountHolder,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF334155),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 3. Card Total Pembayaran
  Widget _buildTotalPaymentCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [dropShadow],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Total Pembayaran',
                style: TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                _formatRupiah(widget.totalPayment),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: brandGreen,
                ),
              ),
            ],
          ),
          GestureDetector(
            onTap: () => _copyToClipboard(widget.totalPayment.toString(), 'Jumlah pembayaran'),
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.copy_rounded, size: 14, color: Color(0xFF475569)),
                  SizedBox(width: 5),
                  Text(
                    'Salin Jumlah',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 4. Card Petunjuk Pembayaran
  Widget _buildInstructionsCard(TransferOption opt) {
    final isBank = opt.type == TransferType.bank;

    final tabs = isBank
        ? ['M-Banking', 'ATM', 'Internet Banking']
        : ['Aplikasi ${opt.name}', 'Transfer Saldo', 'Scan QR'];

    final instructions = _getInstructions(opt, _selectedInstructionTab);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [dropShadow],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Petunjuk Pembayaran',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 12),

          // Tab Pilihan Cara Bayar
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(tabs.length, (idx) {
                final isSelected = _selectedInstructionTab == idx;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedInstructionTab = idx;
                      });
                    },
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFFA5DFBF) : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        tabs[idx],
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isSelected ? const Color(0xFF0F5132) : const Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),

          const SizedBox(height: 14),

          // Langkah-langkah
          ...List.generate(instructions.length, (i) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE2E8F0),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      instructions[i],
                      style: const TextStyle(
                        fontSize: 12.8,
                        color: Color(0xFF334155),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  List<String> _getInstructions(TransferOption opt, int tabIndex) {
    if (opt.type == TransferType.bank) {
      if (tabIndex == 0) {
        // M-Banking
        final activeVa = (_midtransVaNumber ?? opt.accountNumber).replaceAll(' ', '');
        return [
          'Buka aplikasi Mobile Banking ($_displayBankName) di ponsel Anda.',
          'Pilih menu "Transfer" lalu pilih "Virtual Account" atau "Antar Rekening".',
          'Masukkan nomor rekening/VA: $activeVa',
          'Periksa nominal transfer: ${_formatRupiah(widget.totalPayment)} dan pastikan nama penerima ${opt.accountHolder}.',
          'Masukkan PIN m-Banking Anda untuk menyelesaikan transaksi.',
          'Simpan bukti transfer dan tekan tombol "Saya Sudah Bayar" di bawah.',
        ];
      } else if (tabIndex == 1) {
        // ATM
        final activeVa = (_midtransVaNumber ?? opt.accountNumber).replaceAll(' ', '');
        return [
          'Masukkan kartu ATM dan PIN Anda di mesin ATM.',
          'Pilih menu "Transaksi Lainnya" > "Transfer".',
          'Pilih ke Rekening Bank atau Virtual Account.',
          'Masukkan nomor rekening tujuan: $activeVa',
          'Masukkan jumlah transfer tepat sebesar: ${_formatRupiah(widget.totalPayment)}',
          'Periksa detail pembayaran di layar dan tekan "Ya / Benar".',
          'Ambil struk transaksi sebagai bukti pembayaran.',
        ];
      } else {
        // Internet Banking
        final activeVa = (_midtransVaNumber ?? opt.accountNumber).replaceAll(' ', '');
        return [
          'Login ke portal Internet Banking $_displayBankName Anda.',
          'Pilih menu "Transfer Dana" > "Transfer ke Virtual Account".',
          'Masukkan nomor Virtual Account: $activeVa',
          'Pastikan rincian tagihan sudah sesuai dengan total pesanan.',
          'Masukkan otentikasi token / SMS OTP untuk memverifikasi pembayaran.',
          'Transaksi selesai, simpan bukti transfer.',
        ];
      }
    } else {
      // E-Wallet (DANA, GoPay, OVO)
      if (tabIndex == 0) {
        return [
          'Buka aplikasi ${opt.name} di ponsel Anda.',
          'Pilih menu "Kirim" atau "Transfer".',
          'Pilih kirim ke "Nomor HP / Akun ${opt.name}".',
          'Masukkan nomor akun tujuan: ${opt.accountNumber}',
          'Masukkan nominal tepat: ${_formatRupiah(widget.totalPayment)}',
          'Konfirmasi nama penerima (${opt.accountHolder}) dan masukkan PIN ${opt.name}.',
          'Selesai! Tekan tombol "Saya Sudah Bayar" di bawah.',
        ];
      } else if (tabIndex == 1) {
        return [
          'Pastikan saldo ${opt.name} Anda mencukupi sebesar ${_formatRupiah(widget.totalPayment)}.',
          'Klik menu Kirim Saldo ke Akun ${opt.name}.',
          'Ketik nomor telepon: ${opt.accountNumber}',
          'Cek kembali rincian konfirmasi pembayaran.',
          'Masukkan PIN keamanan akun Anda.',
        ];
      } else {
        return [
          'Gunakan fitur Transfer instan pada aplikasi ${opt.name}.',
          'Masukkan nomor kontak penerima: ${opt.accountNumber}',
          'Ketik pesan referensi: "Order MBG"',
          'Lakukan verifikasi sidik jari atau PIN Anda.',
        ];
      }
    }
  }

  // 5. Pinned Bottom Action Bar
  Widget _buildBottomActionBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 14 + MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.15),
            offset: Offset(0, -3),
            blurRadius: 6.0,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Tombol Utama: Bayar di Simulator Midtrans (auto salin VA/URL)
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: _openMidtransSimulator,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F382B),
                foregroundColor: Colors.white,
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.open_in_new_rounded, size: 18),
                  SizedBox(width: 8),
                  Text(
                    'Bayar di Web Midtrans',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Tombol Kedua: Saya Sudah Bayar / Cek Status
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: _handleConfirmPayment,
              style: ElevatedButton.styleFrom(
                backgroundColor: brandGreen,
                foregroundColor: Colors.white,
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline_rounded, size: 19),
                  SizedBox(width: 8),
                  Text(
                    'Saya Sudah Bayar / Cek Status',
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
