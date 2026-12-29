import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'fcm_service.dart';

class ApiService {
  static const String baseUrl = 'https://mybiggrocery.up.railway.app/api';
  static const String _tokenKey = 'sanctum_token';

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  static Future<Map<String, String>> _headers({bool withAuth = true}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'ngrok-skip-browser-warning': 'true',
    };
    if (withAuth) {
      final token = await getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  static Map<String, dynamic> _decodeResponse(http.Response response) {
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }
    throw Exception(
      body['message'] ?? 'Terjadi kesalahan (${response.statusCode})',
    );
  }

  // --- Auth ---
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
    String? fcmToken,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: await _headers(withAuth: false),
      body: jsonEncode({
        'email': email,
        'password': password,
        'role': 'pembeli',
        if (fcmToken != null) 'fcm_token': fcmToken,
      }),
    );
    final data = _decodeResponse(res);
    if (data['token'] != null) {
      await saveToken(data['token'] as String);
      FcmService.initAndSyncToken();
    }
    return data;
  }

  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    String? phone,
    String? fcmToken,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: await _headers(withAuth: false),
      body: jsonEncode({
        'name': name,
        'email': email,
        'password': password,
        'phone': phone,
        'role': 'pembeli',
        if (fcmToken != null) 'fcm_token': fcmToken,
      }),
    );
    final data = _decodeResponse(res);
    if (data['token'] != null) {
      await saveToken(data['token'] as String);
      FcmService.initAndSyncToken();
    }
    return data;
  }

  static Future<Map<String, dynamic>> googleLogin({
    String? idToken,
    String? accessToken,
    String? fcmToken,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/google'),
      headers: await _headers(withAuth: false),
      body: jsonEncode({
        if (idToken != null) 'id_token': idToken,
        if (accessToken != null) 'access_token': accessToken,
        'role': 'pembeli',
        if (fcmToken != null) 'fcm_token': fcmToken,
      }),
    );
    final data = _decodeResponse(res);
    if (data['token'] != null) {
      await saveToken(data['token'] as String);
      FcmService.initAndSyncToken();
    }
    return data;
  }

  static Future<void> updateFcmToken(String fcmToken) async {
    await http.put(
      Uri.parse('$baseUrl/auth/fcm-token'),
      headers: await _headers(),
      body: jsonEncode({'fcm_token': fcmToken}),
    );
  }

  static Future<Map<String, dynamic>> getMe() async {
    final res = await http.get(
      Uri.parse('$baseUrl/auth/me'),
      headers: await _headers(),
    );
    return _decodeResponse(res);
  }

  static Future<Map<String, dynamic>> updateProfile({
    String? name,
    String? username,
    String? phone,
    String? transactionPin,
    String? avatar,
  }) async {
    final res = await http.put(
      Uri.parse('$baseUrl/auth/profile'),
      headers: await _headers(),
      body: jsonEncode({
        if (name != null) 'name': name,
        if (username != null) 'username': username,
        if (phone != null) 'phone': phone,
        if (transactionPin != null) 'transaction_pin': transactionPin,
        if (avatar != null) 'avatar': avatar,
      }),
    );
    return _decodeResponse(res);
  }

  static Future<void> logout() async {
    try {
      await http.post(
        Uri.parse('$baseUrl/auth/logout'),
        headers: await _headers(),
      );
    } finally {
      await clearToken();
    }
  }

  static Future<Map<String, dynamic>> verifyResetPin({
    required String identifier,
    required String pin,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/verify-reset-pin'),
      headers: await _headers(withAuth: false),
      body: jsonEncode({'identifier': identifier, 'pin': pin}),
    );
    return _decodeResponse(res);
  }

  static Future<Map<String, dynamic>> resetPasswordByPin({
    required String identifier,
    required String pin,
    required String password,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/reset-password-by-pin'),
      headers: await _headers(withAuth: false),
      body: jsonEncode({
        'identifier': identifier,
        'pin': pin,
        'password': password,
      }),
    );
    return _decodeResponse(res);
  }

  static Future<Map<String, dynamic>> verifyPin(String pin) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/verify-pin'),
      headers: await _headers(),
      body: jsonEncode({'pin': pin}),
    );
    return _decodeResponse(res);
  }

  // --- Katalog & Produk ---
  static Future<Map<String, dynamic>> getHome() async {
    final res = await http.get(
      Uri.parse('$baseUrl/buyer/home'),
      headers: await _headers(withAuth: false),
    );
    return _decodeResponse(res);
  }

  static Future<List<dynamic>> getProducts({
    String? categorySlug,
    String? search,
  }) async {
    final params = <String, String>{'per_page': '100'};
    if (categorySlug != null && categorySlug.isNotEmpty) {
      params['category_slug'] = categorySlug;
    }
    if (search != null && search.isNotEmpty) {
      params['search'] = search;
    }
    final uri = Uri.parse(
      '$baseUrl/buyer/products',
    ).replace(queryParameters: params);
    final res = await http.get(uri, headers: await _headers(withAuth: false));
    final data = _decodeResponse(res);
    return (data['data'] as List<dynamic>?) ?? [];
  }

  // --- Keranjang ---
  static Future<List<dynamic>> getCart() async {
    final res = await http.get(
      Uri.parse('$baseUrl/buyer/cart'),
      headers: await _headers(),
    );
    final data = _decodeResponse(res);
    return (data['items'] as List<dynamic>?) ?? [];
  }

  static Future<void> addToCart({
    required int productId,
    int quantity = 1,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/buyer/cart'),
      headers: await _headers(),
      body: jsonEncode({'product_id': productId, 'quantity': quantity}),
    );
    _decodeResponse(res);
  }

  // --- Alamat ---
  static Future<List<dynamic>> getAddresses() async {
    final res = await http.get(
      Uri.parse('$baseUrl/buyer/addresses'),
      headers: await _headers(),
    );
    final data = _decodeResponse(res);
    return (data['addresses'] as List<dynamic>?) ?? [];
  }

  static Future<Map<String, dynamic>> addAddress({
    required String namaPenerima,
    required String phone,
    required String area,
    required String street,
    String? detail,
    bool isUtama = false,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/buyer/addresses'),
      headers: await _headers(),
      body: jsonEncode({
        'nama_penerima': namaPenerima,
        'phone': phone,
        'area': area,
        'street': street,
        'detail': detail,
        'is_utama': isUtama,
      }),
    );
    return _decodeResponse(res);
  }

  static Future<void> updateAddress({
    required int id,
    String? namaPenerima,
    String? phone,
    String? area,
    String? street,
    String? detail,
    bool? isUtama,
  }) async {
    final res = await http.put(
      Uri.parse('$baseUrl/buyer/addresses/$id'),
      headers: await _headers(),
      body: jsonEncode({
        if (namaPenerima != null) 'nama_penerima': namaPenerima,
        if (phone != null) 'phone': phone,
        if (area != null) 'area': area,
        if (street != null) 'street': street,
        if (detail != null) 'detail': detail,
        if (isUtama != null) 'is_utama': isUtama,
      }),
    );
    _decodeResponse(res);
  }

  static Future<void> deleteAddress(int id) async {
    final res = await http.delete(
      Uri.parse('$baseUrl/buyer/addresses/$id'),
      headers: await _headers(),
    );
    _decodeResponse(res);
  }

  // --- Checkout & Pesanan ---
  static Future<Map<String, dynamic>> checkout({
    int? addressId,
    required String paymentMethod,
    required List<Map<String, dynamic>> items,
    int? totalPrice,
    String? deliveryNote,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/buyer/checkout'),
      headers: await _headers(),
      body: jsonEncode({
        if (addressId != null) 'address_id': addressId,
        'payment_method': paymentMethod,
        'items': items,
        if (totalPrice != null) 'total_price': totalPrice,
        if (deliveryNote != null) 'delivery_note': deliveryNote,
      }),
    );
    return _decodeResponse(res);
  }

  static Future<List<dynamic>> getOrders({String? status}) async {
    final uri = Uri.parse(
      '$baseUrl/buyer/orders',
    ).replace(queryParameters: status != null ? {'status': status} : null);
    final res = await http.get(uri, headers: await _headers());
    final data = _decodeResponse(res);
    return (data['orders'] as List<dynamic>?) ?? [];
  }

  static Future<void> confirmPayment(int orderId) async {
    final res = await http.post(
      Uri.parse('$baseUrl/buyer/orders/$orderId/confirm-payment'),
      headers: await _headers(),
      body: jsonEncode({}),
    );
    _decodeResponse(res);
  }

  static Future<Map<String, dynamic>> chargeMidtrans(int orderId, {String? channel}) async {
    final res = await http.post(
      Uri.parse('$baseUrl/buyer/orders/$orderId/midtrans-charge'),
      headers: await _headers(),
      body: jsonEncode({
        if (channel != null && channel.isNotEmpty) 'channel': channel,
      }),
    );
    return _decodeResponse(res);
  }

  static Future<Map<String, dynamic>> checkMidtransStatus(int orderId) async {
    final res = await http.get(
      Uri.parse('$baseUrl/buyer/orders/$orderId/payment-status'),
      headers: await _headers(),
    );
    return _decodeResponse(res);
  }

  static Future<void> confirmReceived(int orderId) async {
    final res = await http.post(
      Uri.parse('$baseUrl/buyer/orders/$orderId/confirm-received'),
      headers: await _headers(),
      body: jsonEncode({}),
    );
    _decodeResponse(res);
  }

  static Future<Map<String, dynamic>> cancelOrder(int orderId, {String? reason}) async {
    final res = await http.post(
      Uri.parse('$baseUrl/buyer/orders/$orderId/cancel'),
      headers: await _headers(),
      body: jsonEncode({
        if (reason != null && reason.trim().isNotEmpty) 'cancellation_reason': reason.trim(),
      }),
    );
    return _decodeResponse(res);
  }

  static Future<Map<String, dynamic>> submitReview({
    required String productName,
    required int rating,
    String? comment,
    String? image,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/buyer/reviews'),
      headers: await _headers(),
      body: jsonEncode({
        'product_name': productName,
        'rating': rating,
        if (comment != null && comment.isNotEmpty) 'comment': comment,
        if (image != null && image.isNotEmpty) 'image': image,
      }),
    );
    return _decodeResponse(res);
  }

  static Future<Map<String, dynamic>> submitOrderReview({
    required int orderId,
    required int productId,
    required int rating,
    String? comment,
    String? image,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/buyer/orders/$orderId/reviews'),
      headers: await _headers(),
      body: jsonEncode({
        'product_id': productId,
        'rating': rating,
        if (comment != null && comment.isNotEmpty) 'comment': comment,
        if (image != null && image.isNotEmpty) 'image': image,
      }),
    );
    return _decodeResponse(res);
  }

  static Future<List<dynamic>> getNotifications() async {
    final res = await http.get(
      Uri.parse('$baseUrl/buyer/notifications'),
      headers: await _headers(),
    );
    final data = _decodeResponse(res);
    return (data['notifications'] as List<dynamic>?) ?? [];
  }

  // --- Chats ---
  static Future<int?> resolveStoreIdByName(String storeName) async {
    try {
      final products = await getProducts();
      for (final p in products) {
        final store = p['store'] as Map<String, dynamic>?;
        final name = (store?['name'] ?? '').toString();
        if (name.toLowerCase() == storeName.toLowerCase()) {
          return (store?['id'] as num?)?.toInt();
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<List<dynamic>> getChats() async {
    final res = await http.get(
      Uri.parse('$baseUrl/buyer/chats'),
      headers: await _headers(),
    );
    final data = _decodeResponse(res);
    return (data['chats'] as List<dynamic>?) ?? [];
  }

  static Future<List<dynamic>> getChatMessages(int storeId) async {
    final res = await http.get(
      Uri.parse('$baseUrl/buyer/chats/$storeId'),
      headers: await _headers(),
    );
    final data = _decodeResponse(res);
    return (data['messages'] as List<dynamic>?) ?? [];
  }

  static Future<List<dynamic>> getPromos() async {
    final res = await http.get(
      Uri.parse('$baseUrl/promos'),
      headers: await _headers(withAuth: false),
    );
    final data = _decodeResponse(res);
    return (data['promos'] as List<dynamic>?) ?? [];
  }

  static Future<void> sendMessage(int storeId, String message) async {
    final res = await http.post(
      Uri.parse('$baseUrl/buyer/chats/$storeId'),
      headers: await _headers(),
      body: jsonEncode({'message': message}),
    );
    _decodeResponse(res);
  }
}
