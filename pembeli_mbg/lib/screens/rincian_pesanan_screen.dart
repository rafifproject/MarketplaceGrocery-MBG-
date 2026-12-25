import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/order_service.dart';
import '../widgets/mbg_background.dart';
import 'informasi_order_screen.dart';
import 'pembeli_home_screen.dart';

class RincianPesananScreen extends StatelessWidget {
  final OrderItemData? order;

  const RincianPesananScreen({super.key, this.order});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: MbgBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const SizedBox(height: 12),
              // Header Pill Hijau Floating (Sesuai Figma)
              _buildHeaderPill(context, 'Rincian Pesanan'),
              const SizedBox(height: 16),

              // Scrollable Order Details
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
                  children: [
                    // Card 1: Estimasi Pengiriman & Alamat
                    _buildCardEstimasiAlamat(context),
                    const SizedBox(height: 14),

                    // Card 2: Toko & Produk & Subtotal
                    _buildCardProdukSubtotal(),
                    const SizedBox(height: 14),

                    // Card 3: No. Pesanan & Waktu
                    _buildCardInfoPesanan(),
                    if (['belum_bayar', 'belum_diproses', 'dikemas'].contains(order?.rawStatus) &&
                        order?.orderId != null) ...[
                      const SizedBox(height: 18),
                      _buildCancelOrderButton(context),
                    ],
                    if (order?.rawStatus == 'dikirim' && order?.orderId != null) ...[
                      const SizedBox(height: 18),
                      _buildConfirmReceivedButton(context),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCancelOrderButton(BuildContext context) {
    bool isLoading = false;
    return StatefulBuilder(
      builder: (ctx, setBtnState) => SizedBox(
        width: double.infinity,
        height: 48,
        child: OutlinedButton.icon(
          onPressed: isLoading
              ? null
              : () async {
                  final reasonCtrl = TextEditingController();
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (dCtx) => AlertDialog(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      title: const Text(
                        'Batalkan Pesanan?',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
                      ),
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Pesanan yang belum dikirim dapat dibatalkan. Stok produk akan dikembalikan otomatis.',
                            style: TextStyle(fontSize: 13, color: Color(0xFF475569), height: 1.4),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: reasonCtrl,
                            maxLines: 2,
                            decoration: InputDecoration(
                              hintText: 'Alasan pembatalan (opsional)',
                              hintStyle: const TextStyle(fontSize: 13),
                              filled: true,
                              fillColor: const Color(0xFFF8FAFC),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                              ),
                            ),
                          ),
                        ],
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dCtx, false),
                          child: const Text('Kembali', style: TextStyle(color: Color(0xFF64748B))),
                        ),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(dCtx, true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEF4444),
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Ya, Batalkan'),
                        ),
                      ],
                    ),
                  );
                  if (ok != true || !ctx.mounted) return;
                  setBtnState(() => isLoading = true);
                  try {
                    await ApiService.cancelOrder(order!.orderId!, reason: reasonCtrl.text);
                    await OrderService.instance.syncFromApi();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        backgroundColor: Color(0xFFEF4444),
                        content: Text('Pesanan berhasil dibatalkan.'),
                      ),
                    );
                    Navigator.pop(context, true);
                  } catch (e) {
                    if (ctx.mounted) setBtnState(() => isLoading = false);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: Colors.redAccent,
                        content: Text('Gagal membatalkan: ${e.toString().replaceFirst('Exception: ', '')}'),
                      ),
                    );
                  }
                },
          icon: isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFEF4444)),
                )
              : const Icon(Icons.cancel_outlined, color: Color(0xFFEF4444)),
          label: Text(
            isLoading ? 'Membatalkan...' : 'Batalkan Pesanan',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFFEF4444),
            ),
          ),
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            side: const BorderSide(color: Color(0xFFEF4444), width: 1.5),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
    );
  }

  Widget _buildConfirmReceivedButton(BuildContext context) {
    bool isLoading = false;
    return StatefulBuilder(
      builder: (ctx, setBtnState) => SizedBox(
        width: double.infinity,
        height: 48,
        child: ElevatedButton.icon(
          onPressed: isLoading
              ? null
              : () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (dCtx) => AlertDialog(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      title: const Text(
                        'Konfirmasi Pesanan Diterima',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
                      ),
                      content: const Text(
                        'Pastikan barang sudah Anda terima dengan baik. Setelah dikonfirmasi, status menjadi Selesai dan dana diteruskan ke penjual.',
                        style: TextStyle(fontSize: 13.5, height: 1.4),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dCtx, false),
                          child: const Text('Batal', style: TextStyle(color: Color(0xFF64748B))),
                        ),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(dCtx, true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF01A852),
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Ya, Diterima'),
                        ),
                      ],
                    ),
                  );
                  if (ok != true || !ctx.mounted) return;
                  setBtnState(() => isLoading = true);
                  try {
                    await ApiService.confirmReceived(order!.orderId!);
                    await OrderService.instance.syncFromApi();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        backgroundColor: Color(0xFF01A852),
                        content: Text('Pesanan selesai! Dana telah diteruskan ke penjual.'),
                      ),
                    );
                    Navigator.pop(context, true);
                  } catch (e) {
                    if (ctx.mounted) setBtnState(() => isLoading = false);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: Colors.redAccent,
                        content: Text('Gagal konfirmasi: ${e.toString().replaceFirst('Exception: ', '')}'),
                      ),
                    );
                  }
                },
          icon: isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.check_circle_outline_rounded),
          label: Text(
            isLoading ? 'Memproses...' : 'Pesanan Diterima',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF01A852),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
    );
  }

  /// Floating Green Header Pill
  Widget _buildHeaderPill(BuildContext context, String title) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      height: 56,
      decoration: BoxDecoration(
        color: const Color(0xFF96C496),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.18),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            behavior: HitTestBehavior.opaque,
            child: const Icon(
              Icons.undo_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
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

  /// Card 1: Estimasi Tiba + Info Pengiriman + Alamat Pengiriman
  Widget _buildCardEstimasiAlamat(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
          // Banner Hijau Atas Card: "Estimasi Tiba : 20-30 min"
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFF8BBF8B),
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Text(
              'Status: ${order?.statusText ?? 'Diproses'} • ${order?.deliveryTime ?? '20–30 min'}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Info Pengiriman
                const Text(
                  'Info Pengiriman',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E2022),
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'GrabExpress',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF666666),
                  ),
                ),
                const SizedBox(height: 12),

                // Baris Status Kurir (tap untuk lihat Status Pengiriman)
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => InformasiOrderScreen(order: order),
                      ),
                    );
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.local_shipping_outlined,
                        size: 22,
                        color: Color(0xFF1E2022),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              order?.deliveryNote ?? 'Pesanan sedang diproses',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1E2022),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _formatOrderTime(order?.createdAt),
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF888888),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFF94A3B8),
                        size: 20,
                      ),
                    ],
                  ),
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Divider(height: 1, color: Color(0xFFEEEEEE)),
                ),

                // Alamat Pengiriman
                const Text(
                  'Alamat Pengiriman',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E2022),
                  ),
                ),
                const SizedBox(height: 10),

                // Baris Alamat
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.location_on,
                      size: 22,
                      color: Color(0xFF1E2022),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order?.addressText ?? 'Alamat pengiriman tersimpan',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1E2022),
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Card 2: Toko Sayur Mbak Putri + Produk Baby Pak Choi + Subtotal
  Widget _buildCardProdukSubtotal() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
          // Nama Toko
          Row(
            children: [
              const Icon(
                Icons.storefront_rounded,
                size: 20,
                color: Color(0xFFE0AA54),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  order?.storeName ?? 'Toko',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E2022),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: Color(0xFFE5E5E5)),
          const SizedBox(height: 12),

          // Baris Produk
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Gambar Produk
              Container(
                width: 78,
                height: 78,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: const Color(0xFFF9F9F9),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: _buildOrderProductImage(),
                ),
              ),
              const SizedBox(width: 14),

              // Detail Produk: Judul di atas & Harga di bawah
              Expanded(
                child: SizedBox(
                  height: 78,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        order?.productTitle ?? 'Produk',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1E2022),
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            order?.price ?? 'Rp0',
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFC47D2B),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF5E6),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              order?.quantity ?? 'x1',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF6B8A32),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFD2D2D2)),
          const SizedBox(height: 12),

          // Rincian Subtotal
          _buildSubtotalRow('Total Pembayaran', order?.totalPrice ?? 'Rp0'),
        ],
      ),
    );
  }

  Widget _buildSubtotalRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF666666),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFF444444),
          ),
        ),
      ],
    );
  }

  /// Card 3: No. Pesanan + Metode Pembayaran + Waktu
  Widget _buildCardInfoPesanan() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.08),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'No. Pesanan',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E2022),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  order?.orderCode ?? '-',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF444444),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: Color(0xFFD2D2D2)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Metode Pembayaran',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF666666),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                order?.paymentMethod ?? '-',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF444444),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: Color(0xFFD2D2D2)),
          const SizedBox(height: 10),
          _buildInfoRow('Waktu Pemesanan', _formatOrderTime(order?.createdAt)),
          const SizedBox(height: 6),
          _buildInfoRow('Status Pesanan', order?.statusText ?? '-'),
        ],
      ),
    );
  }

  Widget _buildOrderProductImage() {
    final img = (order?.productImage ?? '').trim();
    if (img.startsWith('data:image')) {
      final idx = img.indexOf('base64,');
      if (idx != -1) {
        try {
          return Image.memory(
            base64Decode(img.substring(idx + 7)),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.shopping_bag_outlined,
              size: 38,
              color: Color(0xFF01A852),
            ),
          );
        } catch (_) {}
      }
    }
    if (img.startsWith('http://') || img.startsWith('https://')) {
      return Image.network(
        img,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(
          Icons.shopping_bag_outlined,
          size: 38,
          color: Color(0xFF01A852),
        ),
      );
    }
    return Image.asset(
      img.isNotEmpty ? img : 'assets/images/daging_wagyu.png',
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => const Icon(
        Icons.shopping_bag_outlined,
        size: 38,
        color: Color(0xFF01A852),
      ),
    );
  }

  String _formatOrderTime(String? raw) {
    if (raw == null || raw.isEmpty || raw == '-') return '-';
    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt == null) return raw;
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}, $hh:$mm';
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF666666),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFF444444),
          ),
        ),
      ],
    );
  }
}
