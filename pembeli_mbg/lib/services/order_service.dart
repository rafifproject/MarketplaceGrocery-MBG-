import 'package:flutter/material.dart';
import 'api_service.dart';
import '../screens/pembeli_home_screen.dart';
import '../screens/pembayaran_transfer_screen.dart';

class OrderService {
  OrderService._();
  static final OrderService instance = OrderService._();
  final Map<String, int> _orderIdsByProduct = {};
  String? _lastCheckoutProduct;
  DateTime? _lastCheckoutAt;
  String? lastCheckoutError;

  Future<void> syncFromApi() async {
    try {
      final rawOrders = await ApiService.getOrders();
      if (rawOrders.isEmpty) return;

      final mapped = rawOrders.map<OrderItemData>((o) {
        final items = (o['items'] as List<dynamic>?) ?? [];
        final firstItem = items.isNotEmpty ? items.first as Map<String, dynamic> : <String, dynamic>{};
        final store = (o['store'] as Map<String, dynamic>?) ?? <String, dynamic>{};
        final status = (o['status'] ?? 'belum_bayar').toString();

        final categoryStatus = switch (status) {
          'belum_bayar' => 'Belum Bayar',
          'belum_diproses' || 'dikemas' => 'Dikemas',
          'dikirim' => 'Dikirim',
          'selesai' => 'Selesai',
          'dibatalkan' => 'Dibatalkan',
          _ => 'Dikemas',
        };

        final priceNum = (firstItem['price'] as num?)?.toInt() ?? 0;
        final totalNum = (o['total_price'] as num?)?.toInt() ?? 0;
        final qty = (firstItem['quantity'] as num?)?.toInt() ?? 1;
        final addrMap = o['address_snapshot'] is Map
            ? Map<String, dynamic>.from(o['address_snapshot'] as Map)
            : <String, dynamic>{};
        final addrParts = [
          addrMap['nama_penerima'] ?? addrMap['recipient_name'],
          addrMap['phone'],
          addrMap['street'],
          addrMap['area'],
        ].where((e) => e != null && e.toString().trim().isNotEmpty).map((e) => e.toString().trim()).toList();

        final productMap = firstItem['product'] is Map
            ? Map<String, dynamic>.from(firstItem['product'] as Map)
            : <String, dynamic>{};
        final rawItemImg = (firstItem['product_image'] ?? '').toString().trim();
        final rawProdImg = (productMap['image'] ?? '').toString().trim();
        final resolvedImage = (rawItemImg.isNotEmpty && !rawItemImg.startsWith('/data/'))
            ? rawItemImg
            : (rawProdImg.isNotEmpty && !rawProdImg.startsWith('/data/')
                ? rawProdImg
                : 'assets/images/daging_wagyu.png');

        final reviews = (o['reviews'] as List<dynamic>?) ?? [];
        final existingReview = reviews.isNotEmpty
            ? Map<String, dynamic>.from(reviews.first as Map)
            : null;

        final storeAction = switch (status) {
          'belum_bayar' => 'Bayar',
          'belum_diproses' || 'dikemas' => 'Lihat',
          'dikirim' => 'Diterima',
          'selesai' => existingReview != null ? 'Lihat Penilaian' : 'Nilai',
          _ => null,
        };

        final deadlineRaw = o['auto_complete_deadline']?.toString();
        String deliveryNoteText = (o['delivery_note'] ?? 'Status: $categoryStatus').toString();
        if (status == 'dikirim' && deadlineRaw != null && deadlineRaw.isNotEmpty) {
          final deadlineDt = DateTime.tryParse(deadlineRaw)?.toLocal();
          if (deadlineDt != null) {
            final diff = deadlineDt.difference(DateTime.now());
            if (diff.isNegative) {
              deliveryNoteText = 'Segera selesai otomatis';
            } else if (diff.inHours >= 1) {
              deliveryNoteText = 'Otomatis selesai dlm ${diff.inHours} jam';
            } else {
              deliveryNoteText = 'Otomatis selesai dlm ${diff.inMinutes.clamp(1, 59)} mnt';
            }
          }
        }

        return OrderItemData(
          orderId: (o['id'] as num?)?.toInt(),
          productId: (firstItem['product_id'] as num?)?.toInt(),
          storeName: (store['name'] ?? 'Toko').toString(),
          storeAction: storeAction,
          productTitle: (firstItem['product_name'] ?? 'Produk').toString(),
          productImage: resolvedImage,
          price: 'Rp$priceNum',
          quantity: 'x$qty',
          productAction: 'Detail',
          deliveryAsset: status == 'dikirim' || status == 'selesai'
              ? 'assets/images/icon_order_motor.png'
              : 'assets/images/icon_order_box.png',
          deliveryTime: (o['delivery_estimate'] ?? '15–30 min').toString(),
          deliveryNote: deliveryNoteText,
          totalPrice: 'Rp$totalNum',
          statusText: categoryStatus,
          statusColor: status == 'dibatalkan' ? const Color(0xFFEF4444) : const Color(0xFF01A852),
          categoryStatus: categoryStatus,
          orderCode: (o['order_code'] ?? o['id'] ?? '-').toString(),
          paymentMethod: (o['payment_method'] ?? '-').toString().toUpperCase(),
          addressText: addrParts.isNotEmpty ? addrParts.join(' • ') : 'Alamat pengiriman tersimpan',
          createdAt: (o['created_at'] ?? '-').toString(),
          paidAt: o['paid_at']?.toString(),
          shippedAt: o['shipped_at']?.toString(),
          completedAt: o['completed_at']?.toString(),
          updatedAt: o['updated_at']?.toString(),
          rawStatus: status,
          autoCompleteDeadline: deadlineRaw,
          existingReview: existingReview,
        );
      }).toList();

      orders.value = mapped;
    } catch (_) {
      // Tetap gunakan data yang ada jika belum login / offline
    }
  }

  final ValueNotifier<List<OrderItemData>> orders = ValueNotifier<List<OrderItemData>>([]);

  // Tambahkan pesanan yang sedang menunggu pembayaran transfer (Status: Belum Dibayar)
  Future<int?> addPendingTransferOrder({
    required String storeName,
    required String productTitle,
    required String productImage,
    required int unitPrice,
    required int quantity,
    required int totalPayment,
    required TransferOption option,
    String paymentMethod = 'transfer',
  }) async {
    final formatPrice = (int val) {
      final s = val.toString();
      final buf = StringBuffer();
      for (int i = 0; i < s.length; i++) {
        if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
        buf.write(s[i]);
      }
      return 'Rp$buf';
    };

    lastCheckoutError = null;

    // Cek apakah sudah ada item pending sebelumnya dengan orderId valid
    final currentList = List<OrderItemData>.from(orders.value);
    final existingPendingItem = currentList.cast<OrderItemData?>().firstWhere(
          (o) => o != null && o.productTitle == productTitle && o.categoryStatus == 'Belum Bayar' && o.orderId != null,
          orElse: () => null,
        );
    final isDuplicateBurst = _lastCheckoutProduct == productTitle &&
        _lastCheckoutAt != null &&
        DateTime.now().difference(_lastCheckoutAt!).inSeconds < 5;
    if (existingPendingItem != null) {
      return existingPendingItem.orderId;
    }
    if (isDuplicateBurst && _orderIdsByProduct[productTitle] != null) {
      return _orderIdsByProduct[productTitle];
    }

    currentList.removeWhere((item) =>
        item.categoryStatus == 'Belum Bayar' && item.productTitle == productTitle);

    final pendingItem = OrderItemData(
      storeName: storeName,
      storeAction: 'Bayar',
      productTitle: productTitle,
      productImage: productImage,
      price: formatPrice(unitPrice),
      quantity: 'x$quantity',
      productAction: 'Detail',
      deliveryIcon: Icons.timer_outlined,
      deliveryTime: '23:59:45',
      deliveryNote: 'Menunggu transfer (${option.name})',
      totalPrice: formatPrice(totalPayment),
      statusText: 'Belum Dibayar',
      statusColor: const Color(0xFFEA580C), // Warna Oranye Menunggu
      categoryStatus: 'Belum Bayar',
    );

    _lastCheckoutProduct = productTitle;
    _lastCheckoutAt = DateTime.now();

    currentList.insert(0, pendingItem);
    orders.value = currentList;
    try {
      final res = await ApiService.checkout(
        paymentMethod: paymentMethod,
        totalPrice: totalPayment,
        items: [
          {'product_name': productTitle, 'quantity': quantity},
        ],
      );
      final list = res['orders'] as List<dynamic>?;
      if (list != null && list.isNotEmpty) {
        final id = (list.first['id'] as num?)?.toInt();
        if (id != null) {
          _orderIdsByProduct[productTitle] = id;
          await syncFromApi();
          return id;
        }
      }
    } catch (e) {
      lastCheckoutError = e.toString().replaceFirst('Exception: ', '');
    }
    return null;
  }

  Future<void> addCodOrder({
    required String storeName,
    required String productTitle,
    required String productImage,
    required int unitPrice,
    required int quantity,
    required int totalPayment,
  }) async {
    final formatPrice = (int val) {
      final s = val.toString();
      final buf = StringBuffer();
      for (int i = 0; i < s.length; i++) {
        if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
        buf.write(s[i]);
      }
      return 'Rp$buf';
    };

    final codItem = OrderItemData(
      storeName: storeName,
      storeAction: 'Lihat',
      productTitle: productTitle,
      productImage: productImage,
      price: formatPrice(unitPrice),
      quantity: 'x$quantity',
      productAction: 'Detail',
      deliveryAsset: 'assets/images/icon_order_box.png',
      deliveryTime: '15–30 min',
      deliveryNote: 'Bayar di tempat (COD) • Menunggu penjual',
      totalPrice: formatPrice(totalPayment),
      statusText: 'Dikemas',
      statusColor: const Color(0xFF01A852),
      categoryStatus: 'Dikemas',
      paymentMethod: 'COD',
      rawStatus: 'belum_diproses',
    );

    final currentList = List<OrderItemData>.from(orders.value);
    currentList.insert(0, codItem);
    orders.value = currentList;

    try {
      await ApiService.checkout(
        paymentMethod: 'cod',
        totalPrice: totalPayment,
        items: [
          {'product_name': productTitle, 'quantity': quantity},
        ],
      );
      await syncFromApi();
    } catch (_) {}
  }

  // Ubah status pesanan menjadi Dikemas setelah user bayar / verifikasi
  Future<void> markOrderAsPaid(String productTitle, {int? orderId}) async {
    final currentList = List<OrderItemData>.from(orders.value);
    for (int i = 0; i < currentList.length; i++) {
      if ((orderId != null && currentList[i].orderId == orderId) ||
          (currentList[i].productTitle == productTitle &&
              currentList[i].categoryStatus == 'Belum Bayar')) {
        currentList[i] = OrderItemData(
          orderId: currentList[i].orderId,
          productId: currentList[i].productId,
          storeName: currentList[i].storeName,
          storeAction: 'Lihat',
          productTitle: currentList[i].productTitle,
          productImage: currentList[i].productImage,
          price: currentList[i].price,
          quantity: currentList[i].quantity,
          productAction: 'Detail',
          deliveryAsset: 'assets/images/icon_order_box.png',
          deliveryTime: '5–10 min',
          deliveryNote: 'Sedang Dikemas oleh penjual',
          totalPrice: currentList[i].totalPrice,
          statusText: 'Dikemas',
          statusColor: const Color(0xFF01A852),
          categoryStatus: 'Dikemas',
          orderCode: currentList[i].orderCode,
          paymentMethod: currentList[i].paymentMethod,
          addressText: currentList[i].addressText,
          createdAt: currentList[i].createdAt,
          rawStatus: 'belum_diproses',
        );
        break;
      }
    }
    orders.value = currentList;
    final targetId = orderId ?? _orderIdsByProduct[productTitle];
    if (targetId != null) {
      try {
        await ApiService.confirmPayment(targetId);
        await syncFromApi();
      } catch (_) {}
    }
  }
}
