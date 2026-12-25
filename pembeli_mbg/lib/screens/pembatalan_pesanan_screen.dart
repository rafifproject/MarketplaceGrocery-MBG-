import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/order_service.dart';
import '../widgets/mbg_background.dart';
import 'pembeli_home_screen.dart';

class PembatalanPesananScreen extends StatefulWidget {
  final OrderItemData order;

  const PembatalanPesananScreen({super.key, required this.order});

  @override
  State<PembatalanPesananScreen> createState() => _PembatalanPesananScreenState();
}

class _PembatalanPesananScreenState extends State<PembatalanPesananScreen> {
  static const List<String> _presetReasons = [
    'Ingin Mengubah Alamat Pengiriman',
    'Ingin Mengubah Pesanan / Jumlah Produk',
    'Ingin Mengubah Metode Pembayaran',
    'Berubah Pikiran',
    'Penjual Lama Merespons',
  ];

  late String _selectedReason;
  int _currentStep = 0; // 0: Pembatalan diajukan, 1: Proses, 2: Pembatalan disetujui
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedReason = _presetReasons.first;
    if (widget.order.rawStatus == 'dibatalkan') {
      _currentStep = 2;
    }
  }

  String _formatRequestTime() {
    final dt = DateTime.now().toLocal();
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$dd/$mm/${dt.year} $hh:$min';
  }

  void _showReasonPicker() {
    if (_currentStep >= 1 || _isSubmitting) return;
    final customCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Pilih Alasan Pembatalan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E2022),
              ),
            ),
            const SizedBox(height: 12),
            ..._presetReasons.map(
              (reason) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  reason,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: _selectedReason == reason ? FontWeight.w700 : FontWeight.w500,
                    color: _selectedReason == reason ? const Color(0xFF285912) : const Color(0xFF334155),
                  ),
                ),
                trailing: Icon(
                  _selectedReason == reason ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: _selectedReason == reason ? const Color(0xFF01A852) : const Color(0xFFCBD5E1),
                ),
                onTap: () {
                  setState(() => _selectedReason = reason);
                  Navigator.pop(ctx);
                },
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: customCtrl,
              decoration: InputDecoration(
                hintText: 'Atau tulis alasan lainnya...',
                hintStyle: const TextStyle(fontSize: 13),
                filled: true,
                fillColor: const Color(0xFFF4F4F4),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.check_circle, color: Color(0xFF01A852)),
                  onPressed: () {
                    final text = customCtrl.text.trim();
                    if (text.isNotEmpty) {
                      setState(() => _selectedReason = text);
                    }
                    Navigator.pop(ctx);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitCancellation() async {
    if (_currentStep == 2) {
      Navigator.pop(context, true);
      return;
    }
    if (_isSubmitting || widget.order.orderId == null) return;

    setState(() {
      _isSubmitting = true;
      _currentStep = 1; // Proses
    });

    try {
      final res = await ApiService.cancelOrder(widget.order.orderId!, reason: _selectedReason);
      await OrderService.instance.syncFromApi();
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _currentStep = 2; // Pembatalan disetujui
      });
      final refundMsg = res['refund_message']?.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF01A852),
          duration: const Duration(seconds: 4),
          content: Text(
            (refundMsg != null && refundMsg.isNotEmpty)
                ? 'Pembatalan disetujui! $refundMsg'
                : 'Pembatalan disetujui! Stok produk telah dikembalikan.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _currentStep = 0;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.redAccent,
          content: Text('Gagal membatalkan: ${e.toString().replaceFirst('Exception: ', '')}'),
        ),
      );
    }
  }

  Widget _buildProductImage() {
    final img = widget.order.productImage.trim();
    Widget fallback() => const Icon(
          Icons.shopping_bag_outlined,
          size: 36,
          color: Color(0xFF01A852),
        );

    if (img.startsWith('data:image')) {
      final idx = img.indexOf('base64,');
      if (idx != -1) {
        try {
          return Image.memory(
            base64Decode(img.substring(idx + 7)),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => fallback(),
          );
        } catch (_) {}
      }
    } else if (img.startsWith('http://') || img.startsWith('https://')) {
      return Image.network(
        img,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback(),
      );
    } else if (img.startsWith('assets/')) {
      return Image.asset(
        img,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback(),
      );
    }
    return fallback();
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    return Scaffold(
      backgroundColor: Colors.white,
      body: MbgBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const SizedBox(height: 12),
              // Floating Green Header Pill ("Pembatalan Pesanan")
              _buildHeaderPill(context),
              const SizedBox(height: 22),

              // Horizontal 3-Step Stepper
              _buildStepper(),
              const SizedBox(height: 20),

              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Card Produk
                      _buildProductCard(order),
                      const SizedBox(height: 22),

                      // Section 1: Alasan Pembatalan
                      const Text(
                        'Alasan Pembatalan',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0x99000000),
                        ),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: _showReasonPicker,
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF4F4F4),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _selectedReason,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF285912),
                                  ),
                                ),
                              ),
                              if (_currentStep == 0)
                                const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: Color(0xFF285912),
                                  size: 20,
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Section 2: Detail Pengajuan
                      const Text(
                        'Detail Pengajuan',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0x99000000),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4F4F4),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          children: [
                            _buildDetailRow('Diminta oleh', 'Pembeli'),
                            const SizedBox(height: 6),
                            _buildDetailRow('Diminta Pada', _formatRequestTime()),
                            const SizedBox(height: 6),
                            _buildDetailRow(
                              'Nomor Pengajuan',
                              order.orderCode ?? 'ORD-${order.orderId ?? '-'}',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 44),

                      // Bottom Gradient Button: "Batalkan Pesanan" / "Kembali ke Pesanan"
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: GestureDetector(
                          onTap: _isSubmitting ? null : _submitCancellation,
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            width: double.infinity,
                            height: 42,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0xC79FC89F),
                                  Color(0xC775B175),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color.fromRGBO(0, 0, 0, 0.14),
                                  blurRadius: 6,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: _isSubmitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Color(0xFF586A0E),
                                    ),
                                  )
                                : Text(
                                    _currentStep == 2 ? 'Kembali ke Pesanan' : 'Batalkan Pesanan',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF586A0E),
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderPill(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      height: 56,
      decoration: BoxDecoration(
        color: const Color(0xFF9FC89F),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.2),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context, _currentStep == 2),
            behavior: HitTestBehavior.opaque,
            child: const Icon(
              Icons.undo_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Pembatalan Pesanan',
              style: TextStyle(
                fontFamily: 'Baloo Tammudu 2',
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepper() {
    const activeColor = Color(0xFFE0AA54);
    const doneColor = Color(0xFF01A852);
    const inactiveColor = Color(0xFFBDBDBD);

    Color dotColor(int step) {
      if (_currentStep == 2) return doneColor;
      if (step < _currentStep) return doneColor;
      if (step == _currentStep) return activeColor;
      return inactiveColor;
    }

    Color labelColor(int step) {
      if (_currentStep == 2 && step == 2) return doneColor;
      if (step <= _currentStep) return activeColor;
      return const Color(0xFF999999);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26),
            child: Row(
              children: [
                _dot(dotColor(0), isActive: _currentStep == 0),
                Expanded(
                  child: Container(
                    height: 1.5,
                    color: _currentStep >= 1 ? doneColor : inactiveColor,
                  ),
                ),
                _dot(dotColor(1), isActive: _currentStep == 1),
                Expanded(
                  child: Container(
                    height: 1.5,
                    color: _currentStep >= 2 ? doneColor : inactiveColor,
                  ),
                ),
                _dot(dotColor(2), isActive: _currentStep == 2),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Pembatalan diajukan',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: _currentStep == 0 ? FontWeight.w600 : FontWeight.w500,
                  color: labelColor(0),
                ),
              ),
              Text(
                'Proses',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: _currentStep == 1 ? FontWeight.w600 : FontWeight.w500,
                  color: labelColor(1),
                ),
              ),
              Text(
                'Pembatalan disetujui',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: _currentStep == 2 ? FontWeight.w600 : FontWeight.w500,
                  color: labelColor(2),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dot(Color color, {required bool isActive}) {
    final size = isActive ? 12.0 : 9.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }

  Widget _buildProductCard(OrderItemData order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.08),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.storefront_rounded,
                size: 18,
                color: Color(0xFFE0AA54),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  order.storeName,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF292B24),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: Color(0xFFE5E7EB)),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 78,
                height: 70,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: const Color(0xFFF8FAFC),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: _buildProductImage(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.productTitle.replaceAll('\n', ' '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF292B24),
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(
                          order.price,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFBB8123),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2F6E5),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            order.quantity,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF586A0E),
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
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFE5E7EB)),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Color(0xFF666666),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: Color(0xFF666666),
          ),
        ),
      ],
    );
  }
}
