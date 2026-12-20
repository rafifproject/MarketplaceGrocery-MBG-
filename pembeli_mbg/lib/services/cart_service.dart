import 'package:flutter/foundation.dart';
import 'api_service.dart';

class CartItemData {
  final int? productId;
  final String storeName;
  final String productTitle;
  final String productImage;
  final int unitPrice;
  int quantity;

  CartItemData({
    this.productId,
    required this.storeName,
    required this.productTitle,
    required this.productImage,
    required this.unitPrice,
    required this.quantity,
  });
}

/// Service reaktif untuk mengelola jumlah dan item keranjang belanja.
class CartService {
  CartService._();
  static final CartService instance = CartService._();

  /// Reactive notifier untuk total item di keranjang
  final ValueNotifier<int> cartCount = ValueNotifier<int>(0);
  final ValueNotifier<List<CartItemData>> items = ValueNotifier<List<CartItemData>>([]);

  int get count => cartCount.value;

  /// Menambah item ke keranjang
  void addItem({
    int? productId,
    String? storeName,
    String? productTitle,
    String? productImage,
    int? unitPrice,
    int quantity = 1,
  }) {
    if (quantity <= 0) return;
    cartCount.value += quantity;

    if (productTitle != null && productTitle.isNotEmpty) {
      final list = List<CartItemData>.from(items.value);
      final idx = list.indexWhere((e) => e.productTitle == productTitle);
      if (idx >= 0) {
        list[idx].quantity += quantity;
      } else {
        list.insert(
          0,
          CartItemData(
            productId: productId,
            storeName: storeName ?? 'Toko MBG',
            productTitle: productTitle,
            productImage: productImage ?? 'assets/images/daging_wagyu.png',
            unitPrice: unitPrice ?? 0,
            quantity: quantity,
          ),
        );
      }
      items.value = list;
    }

    if (productId != null) {
      ApiService.addToCart(productId: productId, quantity: quantity).catchError((_) {});
    }
  }

  /// Mengurangi item dari keranjang
  void removeItem({int quantity = 1}) {
    if (cartCount.value >= quantity) {
      cartCount.value -= quantity;
    } else {
      cartCount.value = 0;
    }
  }

  /// Mengatur langsung jumlah item keranjang
  void setCount(int newCount) {
    cartCount.value = newCount >= 0 ? newCount : 0;
    if (items.value.isNotEmpty) {
      final list = List<CartItemData>.from(items.value);
      if (newCount <= 0) {
        list.clear();
      } else {
        list.first.quantity = newCount;
      }
      items.value = list;
    }
  }

  /// Mengosongkan keranjang
  void clearCart() {
    cartCount.value = 0;
    items.value = [];
  }

  /// Sinkronisasi item keranjang dari API Laravel
  Future<void> syncFromApi() async {
    try {
      final rawItems = await ApiService.getCart();
      int total = 0;
      final mapped = <CartItemData>[];
      for (final item in rawItems) {
        final qty = (item['quantity'] as num?)?.toInt() ?? 1;
        total += qty;
        final product = item['product'] as Map<String, dynamic>?;
        final store = product?['store'] as Map<String, dynamic>?;
        if (product != null) {
          mapped.add(
            CartItemData(
              productId: (product['id'] as num?)?.toInt(),
              storeName: (store?['name'] ?? 'Toko MBG').toString(),
              productTitle: (product['name'] ?? 'Produk').toString(),
              productImage: (product['image'] ?? 'assets/images/daging_wagyu.png').toString(),
              unitPrice: (product['price'] as num?)?.toInt() ?? 0,
              quantity: qty,
            ),
          );
        }
      }
      cartCount.value = total;
      if (mapped.isNotEmpty) {
        items.value = mapped;
      }
    } catch (_) {
      // Abaikan jika belum login atau offline
    }
  }
}
