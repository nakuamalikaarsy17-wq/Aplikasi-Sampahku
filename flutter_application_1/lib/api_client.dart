import 'dart:async';
import 'dart:convert';
import 'dart:io';

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract interface class CollectionApi {
  Future<Map<String, dynamic>> getCollections();

  Future<Map<String, dynamic>> createCollection({
    required int wasteTypeId,
    required String method,
    required String weightKg,
    int? collectionPointId,
    String? address,
    String? latitude,
    String? longitude,
    String? scheduledAt,
    String? notes,
  });
}

class SampahKuApi implements CollectionApi {
  SampahKuApi({
    String baseUrl = const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'http://10.0.2.2:8000/api',
    ),
  }) : _baseUrl = baseUrl.endsWith('/') ? baseUrl : '$baseUrl/';

  final String _baseUrl;
  final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 15);

  String? _sessionCookie;
  String? csrfToken;

  Future<Map<String, dynamic>> getSession() async {
    final response = await _request('auth.php');
    csrfToken = response['csrf_token'] as String?;
    return response;
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    await getSession();
    final response = await _request(
      'auth_login.php',
      method: 'POST',
      body: {'email': email, 'password': password},
      csrfProtected: true,
    );
    csrfToken = response['csrf_token'] as String?;
    return response;
  }

  Future<void> register(String name, String email, String password) async {
    await getSession();
    await _request(
      'auth_register.php',
      method: 'POST',
      body: {'name': name, 'email': email, 'password': password},
      csrfProtected: true,
    );
  }

  Future<void> logout() async {
    await _request('auth_logout.php', method: 'POST', csrfProtected: true);
    _sessionCookie = null;
    csrfToken = null;
  }

  Future<Map<String, dynamic>> getWallet() => _request('wallet.php');

  Future<Map<String, dynamic>> getCollections() => _request('collections.php');

  Future<Map<String, dynamic>> createCollection({
    required int wasteTypeId,
    required String method,
    required String weightKg,
    int? collectionPointId,
    String? address,
    String? latitude,
    String? longitude,
    String? scheduledAt,
    String? notes,
  }) =>
      _request(
        'collections.php',
        method: 'POST',
        csrfProtected: true,
        body: {
          'waste_type_id': wasteTypeId,
          'method': method,
          'weight_kg': weightKg,
          if (collectionPointId != null)
            'collection_point_id': collectionPointId,
          if (address != null) 'address': address,
          if (latitude != null) 'latitude': latitude,
          if (longitude != null) 'longitude': longitude,
          if (scheduledAt != null) 'scheduled_at': scheduledAt,
          if (notes != null) 'notes': notes,
        },
      );

  Future<Map<String, dynamic>> requestWithdrawal({
    required String method,
    required String provider,
    required String accountNumber,
    required int amount,
  }) =>
      _request(
        'withdrawals.php',
        method: 'POST',
        csrfProtected: true,
        body: {
          'method_type': method,
          'provider_name': provider,
          'account_number': accountNumber,
          'amount': amount,
        },
      );

  Future<Map<String, dynamic>> getMessages({int? conversationId}) {
    final suffix = conversationId == null
        ? ''
        : '?conversation_id=${Uri.encodeQueryComponent('$conversationId')}';
    return _request('get_messages.php$suffix');
  }

  Future<void> sendMessage(String message, {int? conversationId}) async {
    await _request(
      'send_message.php',
      method: 'POST',
      csrfProtected: true,
      body: {
        'message': message,
        if (conversationId != null) 'conversation_id': conversationId,
      },
    );
  }

  Future<Map<String, dynamic>> getAdminDashboard() =>
      _request('admin-dashboard-data.php');

  Future<Map<String, dynamic>> getAdminCollectionPoints() =>
      _request('admin-collection-points.php');

  Future<void> saveAdminCollectionPoint({
    int? id,
    required String name,
    required String address,
    required String latitude,
    required String longitude,
    required bool isActive,
  }) async {
    await _request(
      'admin-collection-points.php',
      method: 'POST',
      csrfProtected: true,
      body: {
        'action': 'save',
        if (id != null) 'id': id,
        'name': name,
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
        'is_active': isActive,
      },
    );
  }

  Future<void> deactivateCollectionPoint(int id) async {
    await _request(
      'admin-collection-points.php',
      method: 'POST',
      csrfProtected: true,
      body: {'action': 'deactivate', 'id': id},
    );
  }

  Future<Map<String, dynamic>> getAdminWithdrawals() =>
      _request('admin-withdrawals.php');

  Future<void> updateDeposit(
    int id,
    String status, {
    String? actualWeightKg,
  }) async {
    await _request(
      'admin-transaction-status.php',
      method: 'POST',
      csrfProtected: true,
      body: {
        'id': id,
        'status': status,
        if (actualWeightKg != null) 'actual_weight_kg': actualWeightKg,
      },
    );
  }

  Future<void> updateWithdrawal(int id, String status) async {
    await _request(
      'admin-withdrawal-status.php',
      method: 'POST',
      csrfProtected: true,
      body: {'id': id, 'status': status},
    );
  }

  Future<Map<String, dynamic>> _request(
    String path, {
    String method = 'GET',
    Map<String, Object?>? body,
    bool csrfProtected = false,
  }) async {
    try {
      final request = await _client.openUrl(
        method,
        Uri.parse(_baseUrl).resolve(path),
      );
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (_sessionCookie != null) {
        request.headers.set(HttpHeaders.cookieHeader, _sessionCookie!);
      }
      if (csrfProtected) {
        final token = csrfToken;
        if (token == null || token.isEmpty) {
          throw const ApiException(
            'Token keamanan belum tersedia. Muat ulang aplikasi dan coba lagi.',
          );
        }
        request.headers.set('X-CSRF-Token', token);
      }
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body));
      }

      final response = await request.close().timeout(
            const Duration(seconds: 25),
          );
      for (final cookie in response.cookies) {
        if (cookie.name == 'PHPSESSID') {
          _sessionCookie = '${cookie.name}=${cookie.value}';
        }
      }

      final text = await utf8.decoder.bind(response).join();
      Object? decoded;
      try {
        decoded = jsonDecode(text);
      } on FormatException {
        throw ApiException(
          'Server mengirim respons yang bukan JSON (HTTP ${response.statusCode}).',
        );
      }
      if (decoded is! Map) {
        throw const ApiException('Format respons server tidak valid.');
      }

      final result = Map<String, dynamic>.from(decoded);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          result['error'] is String
              ? result['error'] as String
              : 'Permintaan gagal (HTTP ${response.statusCode}).',
        );
      }
      final responseToken = result['csrf_token'];
      if (responseToken is String) csrfToken = responseToken;
      return result;
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException(
        'Tidak dapat terhubung ke $_baseUrl. Pastikan PHP berjalan dan base URL sesuai emulator.',
      );
    } on TimeoutException {
      throw const ApiException('Server terlalu lama merespons. Coba lagi.');
    } on HttpException {
      throw const ApiException('Koneksi ke server terputus. Coba lagi.');
    }
  }

  void close() => _client.close(force: true);
}
