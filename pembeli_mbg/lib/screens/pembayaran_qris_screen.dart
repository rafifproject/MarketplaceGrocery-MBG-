import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import '../services/cart_service.dart';
import '../services/order_service.dart';
import 'pembeli_home_screen.dart';
import 'pesanan_selesai_screen.dart';

class PembayaranQrisScreen extends StatefulWidget {
  final int? orderId;
  final int totalPayment;
  final String? productTitle;

  const PembayaranQrisScreen({
    super.key,
    this.orderId,
    required this.totalPayment,
    this.productTitle,
  });

  @override
  State<PembayaranQrisScreen> createState() => _PembayaranQrisScreenState();
}

class _PembayaranQrisScreenState extends State<PembayaranQrisScreen> {
  late int _remainingSeconds;
  Timer? _countdownTimer;
  Timer? _pollTimer;

  bool _isDownloaded = false;
  bool _isLoading = false;
  bool _isCharging = false;
  int? _activeOrderId;
  String? _qrUrl;
  String? _midtransOrderId;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = 299; // 04:59
    _activeOrderId = widget.orderId;
    _startCountdown();
    _initMidtransQris();
  }

  Future<void> _initMidtransQris() async {
    setState(() {
      _isCharging = true;
      _errorMessage = null;
    });

    if (_activeOrderId == null) {
      await OrderService.instance.syncFromApi();
      final list = OrderService.instance.orders.value;
      OrderItemData? match;
      if (widget.productTitle != null) {
        match = list.cast<OrderItemData?>().firstWhere(
              (o) =>
                  o != null &&
                  o.orderId != null &&
                  o.categoryStatus == 'Belum Bayar' &&
                  o.productTitle == widget.productTitle,
              orElse: () => null,
            );
      }
      match ??= list.cast<OrderItemData?>().firstWhere(
            (o) =>
                o != null &&
                o.orderId != null &&
                o.categoryStatus == 'Belum Bayar' &&
                (o.paymentMethod ?? '').toUpperCase() == 'QRIS',
            orElse: () => null,
          );
      _activeOrderId = match?.orderId;
    }

    if (_activeOrderId == null) {
      if (mounted) {
        setState(() {
          _isCharging = false;
          _errorMessage =
              'Order ID belum tersedia. Pastikan pesanan berhasil dibuat di server.';
        });
      }
      return;
    }

    try {
      final res = await ApiService.chargeMidtrans(_activeOrderId!, channel: 'qris');
      if (!mounted) return;
      if (res['paid'] == true) {
        _onPaymentSettled();
        return;
      }
      final mid = res['midtrans'] as Map<String, dynamic>?;
      final url = mid?['qr_url']?.toString();
      if (url == null || url.isEmpty) {
        setState(() {
          _isCharging = false;
          _errorMessage = 'URL QRIS dari Midtrans kosong.';
        });
        return;
      }
      setState(() {
        _qrUrl = url;
        _midtransOrderId = mid?['midtrans_order_id']?.toString();
        _isCharging = false;
      });
      _startPollingStatus();
    } catch (e) {
      if (mounted) {
        final msg = e.toString().replaceFirst('Exception: ', '');
        setState(() {
          _isCharging = false;
          _errorMessage = msg;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.redAccent,
            content: Text('Midtrans QRIS gagal: $msg'),
          ),
        );
      }
    }
  }

  void _startPollingStatus() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) async {
      if (_activeOrderId == null || !mounted) return;
      try {
        final res = await ApiService.checkMidtransStatus(_activeOrderId!);
        if (res['paid'] == true && mounted) {
          _pollTimer?.cancel();
          _onPaymentSettled();
        }
      } catch (_) {}
    });
  }

  Future<void> _onPaymentSettled() async {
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

  void _startCountdown() {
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

  String _formatTimer(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$secs';
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _handleCheckStatus() async {
    if (_activeOrderId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.redAccent,
          content: Text('Order ID belum tersedia. Tap Muat Ulang QRIS.'),
        ),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      final res = await ApiService.checkMidtransStatus(_activeOrderId!);
      if (!mounted) return;
      if (res['paid'] == true) {
        await _onPaymentSettled();
        return;
      }
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFD97706),
          duration: const Duration(seconds: 4),
          content: Text(
            'Status Midtrans: ${res['transaction_status'] ?? 'pending'}. Salin URL QRIS lalu bayar di simulator.sandbox.midtrans.com (menu QRIS).',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.redAccent,
            content: Text('Gagal cek status: ${e.toString().replaceFirst('Exception: ', '')}'),
          ),
        );
      }
    }
  }

  Future<void> _handleCopyQrUrl() async {
    if (_qrUrl == null || _qrUrl!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.redAccent,
          content: Text('URL QRIS belum tersedia. Tunggu atau muat ulang QRIS.'),
        ),
      );
      return;
    }
    await Clipboard.setData(ClipboardData(text: _qrUrl!));
    if (!mounted) return;
    setState(() => _isDownloaded = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF01A852),
        duration: const Duration(seconds: 4),
        content: Text(
          'URL QRIS disalin! Tempel ke simulator.sandbox.midtrans.com (menu QRIS).',
        ),
      ),
    );
  }

  Future<void> _handleDownloadQr() async {
    if (_qrUrl != null && _qrUrl!.isNotEmpty) {
      await _handleCopyQrUrl();
      if (_activeOrderId != null && mounted) {
        try {
          final res = await ApiService.checkMidtransStatus(_activeOrderId!);
          if (res['paid'] == true && mounted) {
            await _onPaymentSettled();
          }
        } catch (_) {}
      }
      return;
    }

    if (_activeOrderId != null) {
      await _initMidtransQris();
      if (_qrUrl != null && _qrUrl!.isNotEmpty) {
        await _handleCopyQrUrl();
      }
      return;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.redAccent,
        content: Text(_errorMessage ?? 'QRIS Midtrans belum siap. Silakan checkout ulang.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: _isLoading ? _buildLoadingView() : _buildQrisView(),
      ),
    );
  }

  // Tampilan Utama Pembayaran QRIS (Persis Gambar 1, 2, dan 4)
  Widget _buildQrisView() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 36),

          // Judul Hijau "Pembayaran QRIS" Sesuai Mockup
          const Text(
            'Pembayaran QRIS',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24.0,
              fontWeight: FontWeight.w700,
              color: Color(0xFF01A852),
              letterSpacing: -0.3,
            ),
          ),

          const SizedBox(height: 16),

          // Banner Notifikasi: "QR Code sudah di download" (Gambar 2)
          if (_isDownloaded) ...[
            Container(
              width: double.infinity,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFD2F4E2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'QR Code sudah di download',
                style: TextStyle(
                  fontSize: 13.0,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ] else ...[
            const SizedBox(height: 30),
          ],

          // Card Kotak Abu-Abu Berisi Gambar QR Code, Timer, & Keterangan
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
            decoration: BoxDecoration(
              color: const Color(0xFFEBEBEB),
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                  color: Color.fromRGBO(0, 0, 0, 0.25),
                  offset: Offset(0, 4),
                  blurRadius: 4.0,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Gambar QR Code Resmi dari Mockup Asli Figma
                Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _isCharging
                        ? const Center(
                            child: CircularProgressIndicator(color: Color(0xFF01A852)),
                          )
                        : (_qrUrl != null && _qrUrl!.isNotEmpty)
                            ? Image.network(
                                _qrUrl!,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) => const Icon(
                                  Icons.qr_code_2_rounded,
                                  size: 200,
                                  color: Colors.black,
                                ),
                              )
                            : Image.asset(
                                'assets/images/qris_code.png',
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) => const Icon(
                                  Icons.qr_code_2_rounded,
                                  size: 200,
                                  color: Colors.black,
                                ),
                              ),
                  ),
                ),

                const SizedBox(height: 24),

                // Waktu Mundur (Countdown Timer e.g. 04:59)
                Text(
                  _formatTimer(_remainingSeconds),
                  style: const TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                ),

                const SizedBox(height: 6),

                // Teks Panduan Scan
                const Text(
                  'Scan waktu di atas berakhir',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF1E293B),
                  ),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: Colors.redAccent,
                    ),
                  ),
                ],
                if (_midtransOrderId != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Midtrans ID: $_midtransOrderId',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF01A852),
                    ),
                  ),
                ],
                if (_qrUrl != null && _qrUrl!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFD1D5DB)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _qrUrl!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF334155),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: _handleCopyQrUrl,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE6F7EE),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Salin',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF01A852),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 28),

          // Tombol Hijau: "Download / Salin URL QRIS"
          GestureDetector(
            onTap: _handleDownloadQr,
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: double.infinity,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFF61C48C),
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Color.fromRGBO(0, 0, 0, 0.25),
                    offset: Offset(0, 4),
                    blurRadius: 4.0,
                  ),
                ],
              ),
              child: Text(
                _qrUrl == null ? 'Muat Ulang QRIS Midtrans' : 'Salin URL QRIS',
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),

          if (_activeOrderId != null) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () async {
                if (_qrUrl != null && _qrUrl!.isNotEmpty) {
                  await Clipboard.setData(ClipboardData(text: _qrUrl!));
                }
                final uri = Uri.parse('https://simulator.sandbox.midtrans.com');
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: double.infinity,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F382B),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.open_in_new_rounded, size: 18, color: Colors.white),
                    SizedBox(width: 8),
                    Text(
                      'Bayar di Web Midtrans',
                      style: TextStyle(
                        fontSize: 14.0,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: _handleCheckStatus,
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: double.infinity,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF01A852), width: 1.5),
                ),
                child: const Text(
                  'Cek Status Pembayaran',
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF01A852),
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // Tampilan Loading Spinner Hijau di Tengah Layar (Persis Gambar 3)
  Widget _buildLoadingView() {
    return Column(
      children: [
        const SizedBox(height: 36),
        const Text(
          'Pembayaran QRIS',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 24.0,
            fontWeight: FontWeight.w700,
            color: Color(0xFF01A852),
            letterSpacing: -0.3,
          ),
        ),
        const Spacer(),
        Center(
          child: SizedBox(
            width: 72,
            height: 72,
            child: CircularProgressIndicator(
              strokeWidth: 6.5,
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF61C48C)),
              backgroundColor: const Color(0xFF61C48C).withValues(alpha: 0.2),
            ),
          ),
        ),
        const Spacer(),
      ],
    );
  }
}
