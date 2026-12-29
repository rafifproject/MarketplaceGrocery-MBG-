import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'fcm_service.dart';

class ApiService {
  static const String baseUrl = 'https://mybiggrocery.up.railway.app/api';
  static const String _tokenKey = 'seller_sanctum_token';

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
        'role': 'penjual',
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
        'role': 'penjual',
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
    required String storeName,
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
        'store_name': storeName,
        'email': email,
        'password': password,
        'phone': phone,
        'role': 'penjual',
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

  static String? resolveStoreAvatar(String? storeName) {
    final s = (storeName ?? '').toLowerCase();
    if (s.contains('rusdi')) return 'assets/images/avatar_rusdi.png';
    if (s.contains('saji cepat') || s.contains('frozen'))
      return 'assets/images/avatar_sajicepat.png';
    if (s.contains('freshoasis') || s.contains('fresh oasis'))
      return 'assets/images/avatar_freshoasis.png';
    if (s.contains('dapur sejahtera'))
      return 'assets/images/avatar_dapursejahtera.png';
    if (s.contains('lestari') || s.contains('sembako'))
      return 'assets/images/avatar_lestari.png';
    return null;
  }

  static Future<Map<String, dynamic>> getMe() async {
    final res = await http.get(
      Uri.parse('$baseUrl/auth/me'),
      headers: await _headers(),
    );
    return _decodeResponse(res);
  }

  static Future<Map<String, dynamic>> updateStore({
    String? name,
    String? description,
    String? phone,
    String? address,
    bool? isOpen,
  }) async {
    final res = await http.put(
      Uri.parse('$baseUrl/seller/store'),
      headers: await _headers(),
      body: jsonEncode({
        if (name != null) 'name': name,
        if (description != null) 'description': description,
        if (phone != null) 'phone': phone,
        if (address != null) 'address': address,
        if (isOpen != null) 'is_open': isOpen,
      }),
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

  // --- Dashboard & Toko ---
  static Future<Map<String, dynamic>> getDashboard() async {
    final res = await http.get(
      Uri.parse('$baseUrl/seller/dashboard'),
      headers: await _headers(),
    );
    return _decodeResponse(res);
  }

  static Future<Map<String, dynamic>> getRevenueSummary({
    required String period,
    String? date,
    int? month,
    int? year,
  }) async {
    final params = <String, String>{'period': period};
    if (date != null) params['date'] = date;
    if (month != null) params['month'] = month.toString();
    if (year != null) params['year'] = year.toString();

    final uri = Uri.parse(
      '$baseUrl/seller/revenue-summary',
    ).replace(queryParameters: params);
    final res = await http.get(uri, headers: await _headers());
    return _decodeResponse(res);
  }

  // --- Produk ---
  static Future<List<dynamic>> getProducts() async {
    final res = await http.get(
      Uri.parse('$baseUrl/seller/products'),
      headers: await _headers(),
    );
    final data = _decodeResponse(res);
    return (data['products'] as List<dynamic>?) ?? [];
  }

  static Future<Map<String, dynamic>> createProduct({
    required int categoryId,
    required String name,
    required int price,
    required int stock,
    String? description,
    String? image,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/seller/products'),
      headers: await _headers(),
      body: jsonEncode({
        'category_id': categoryId,
        'name': name,
        'price': price,
        'stock': stock,
        'description': description,
        'image': image,
      }),
    );
    return _decodeResponse(res);
  }

  static Future<Map<String, dynamic>> updateProduct(
    int productId, {
    int? stock,
    int? price,
    String? name,
    String? description,
    bool? isActive,
  }) async {
    final res = await http.put(
      Uri.parse('$baseUrl/seller/products/$productId'),
      headers: await _headers(),
      body: jsonEncode({
        if (stock != null) 'stock': stock,
        if (price != null) 'price': price,
        if (name != null) 'name': name,
        if (description != null) 'description': description,
        if (isActive != null) 'is_active': isActive,
      }),
    );
    return _decodeResponse(res);
  }

  // --- Pesanan ---
  static Future<List<dynamic>> getOrders({String? status}) async {
    final uri = Uri.parse(
      '$baseUrl/seller/orders',
    ).replace(queryParameters: status != null ? {'status': status} : null);
    final res = await http.get(uri, headers: await _headers());
    final data = _decodeResponse(res);
    return (data['orders'] as List<dynamic>?) ?? [];
  }

  static Future<void> updateOrderStatus({
    required int orderId,
    required String status,
    String? deliveryEstimate,
    String? cancellationReason,
  }) async {
    final res = await http.put(
      Uri.parse('$baseUrl/seller/orders/$orderId/status'),
      headers: await _headers(),
      body: jsonEncode({
        'status': status,
        if (deliveryEstimate != null) 'delivery_estimate': deliveryEstimate,
        if (cancellationReason != null)
          'cancellation_reason': cancellationReason,
      }),
    );
    _decodeResponse(res);
  }

  // --- Dompet & Penarikan ---
  static Future<Map<String, dynamic>> getWallet() async {
    final res = await http.get(
      Uri.parse('$baseUrl/seller/wallet'),
      headers: await _headers(),
    );
    return _decodeResponse(res);
  }

  static Future<void> setTransactionPin(String pin) async {
    final res = await http.post(
      Uri.parse('$baseUrl/seller/pin'),
      headers: await _headers(),
      body: jsonEncode({'pin': pin}),
    );
    _decodeResponse(res);
  }

  static Future<Map<String, dynamic>> storeBankAccount({
    required String bankName,
    required String accountNumber,
    required String accountHolder,
    bool isPrimary = true,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/seller/bank-accounts'),
      headers: await _headers(),
      body: jsonEncode({
        'bank_name': bankName,
        'account_number': accountNumber,
        'account_holder': accountHolder,
        'is_primary': isPrimary,
      }),
    );
    return _decodeResponse(res);
  }

  static Future<Map<String, dynamic>> updateBankAccount({
    required int id,
    String? bankName,
    String? accountNumber,
    String? accountHolder,
  }) async {
    final res = await http.put(
      Uri.parse('$baseUrl/seller/bank-accounts/$id'),
      headers: await _headers(),
      body: jsonEncode({
        if (bankName != null) 'bank_name': bankName,
        if (accountNumber != null) 'account_number': accountNumber,
        if (accountHolder != null) 'account_holder': accountHolder,
      }),
    );
    return _decodeResponse(res);
  }

  static Future<void> deleteBankAccount(int id) async {
    final res = await http.delete(
      Uri.parse('$baseUrl/seller/bank-accounts/$id'),
      headers: await _headers(),
    );
    _decodeResponse(res);
  }

  static Future<Map<String, dynamic>> requestWithdrawal({
    int? bankAccountId,
    String? bankName,
    String? accountNumber,
    String? accountHolder,
    required int amount,
    required String pin,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/seller/withdrawals'),
      headers: await _headers(),
      body: jsonEncode({
        if (bankAccountId != null) 'bank_account_id': bankAccountId,
        if (bankName != null) 'bank_name': bankName,
        if (accountNumber != null) 'account_number': accountNumber,
        if (accountHolder != null) 'account_holder': accountHolder,
        'amount': amount,
        'pin': pin,
      }),
    );
    return _decodeResponse(res);
  }

  static Future<List<dynamic>> getNotifications() async {
    final res = await http.get(
      Uri.parse('$baseUrl/seller/notifications'),
      headers: await _headers(),
    );
    final data = _decodeResponse(res);
    return (data['notifications'] as List<dynamic>?) ?? [];
  }

  // --- Chats ---
  static Future<List<dynamic>> getChats() async {
    final res = await http.get(
      Uri.parse('$baseUrl/seller/chats'),
      headers: await _headers(),
    );
    final data = _decodeResponse(res);
    return (data['chats'] as List<dynamic>?) ?? [];
  }

  static Future<List<dynamic>> getChatMessages(int chatId) async {
    final res = await http.get(
      Uri.parse('$baseUrl/seller/chats/$chatId'),
      headers: await _headers(),
    );
    final data = _decodeResponse(res);
    return (data['messages'] as List<dynamic>?) ?? [];
  }

  static Future<void> sendMessage(int chatId, String message) async {
    final res = await http.post(
      Uri.parse('$baseUrl/seller/chats/$chatId'),
      headers: await _headers(),
      body: jsonEncode({'message': message}),
    );
    _decodeResponse(res);
  }

  // --- Reviews ---
  static Future<List<dynamic>> getReviews() async {
    final res = await http.get(
      Uri.parse('$baseUrl/seller/reviews'),
      headers: await _headers(),
    );
    final data = _decodeResponse(res);
    return (data['reviews'] as List<dynamic>?) ?? [];
  }

  static Future<List<dynamic>> getPromos() async {
    final res = await http.get(
      Uri.parse('$baseUrl/promos'),
      headers: await _headers(withAuth: false),
    );
    final data = _decodeResponse(res);
    return (data['promos'] as List<dynamic>?) ?? [];
  }

  static Future<void> replyReview({
    required int reviewId,
    required String reply,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/seller/reviews/$reviewId/reply'),
      headers: await _headers(),
      body: jsonEncode({'seller_reply': reply}),
    );
    _decodeResponse(res);
  }
}
