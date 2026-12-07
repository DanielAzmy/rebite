import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.message, [this.status = 0]);
  final String message;
  final int status;
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client, String? baseUrl})
    : client = client ?? http.Client(),
      baseUrl = baseUrl ?? configuredUrl;
  static String get configuredUrl =>
      const String.fromEnvironment('REBITE_API_URL').isNotEmpty
      ? const String.fromEnvironment('REBITE_API_URL')
      : 'https://rebite-api.onrender.com/api/v1';
  final http.Client client;
  final String baseUrl;
  // Free Render services need time to start after inactivity.
  Duration get requestTimeout => Duration(
    seconds: Uri.parse(baseUrl).host.endsWith('.onrender.com') ? 90 : 15,
  );
  String? accessToken, _refreshToken;
  Map<String, dynamic>? user;
  Future<void>? _refreshing;
  int _generation = 0;
  static String newKey() => List.generate(
    24,
    (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
    String? idempotencyKey,
  }) async {
    final generation = _generation;
    Future<http.Response> send() async {
      final req = http.Request(method, Uri.parse('$baseUrl$path'));
      req.headers['Content-Type'] = 'application/json';
      if (authenticated && accessToken != null) {
        req.headers['Authorization'] = 'Bearer $accessToken';
      }
      if (idempotencyKey != null) {
        req.headers['Idempotency-Key'] = idempotencyKey;
      }
      if (body != null) req.body = jsonEncode(body);
      return http.Response.fromStream(
        await client.send(req).timeout(requestTimeout),
      );
    }

    try {
      var response = await send();
      if (response.statusCode == 401 &&
          authenticated &&
          _refreshToken != null) {
        final refresh = _refreshing ??= _refresh();
        try {
          await refresh;
        } finally {
          if (identical(_refreshing, refresh)) _refreshing = null;
        }
        if (generation != _generation) {
          throw const ApiException('انتهت الجلسة. سجل الدخول مجدداً.', 401);
        }
        response = await send();
      }
      if (authenticated && generation != _generation) {
        throw const ApiException('انتهت الجلسة.', 401);
      }
      return decode(response);
    } on TimeoutException {
      throw const ApiException('انتهت مهلة الاتصال. أعد المحاولة.');
    } on http.ClientException {
      throw const ApiException(
        'تعذر الاتصال بالخادم. تحقق من تشغيل الخدمة والاتصال.',
      );
    }
  }

  Map<String, dynamic> decode(http.Response response) {
    Map<String, dynamic> data;
    try {
      data = response.body.isEmpty
          ? {}
          : jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException('استجابة غير صالحة من الخادم.', response.statusCode);
    }
    if (response.statusCode >= 400) {
      final code = data['error']?['code'];
      final message = switch (code) {
        'invalid_credentials' => 'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
        'email_or_phone_in_use' => 'البريد الإلكتروني أو الهاتف مسجل بالفعل.',
        'insufficient_stock' => 'الكمية المطلوبة لم تعد متاحة.',
        'invalid_session' ||
        'invalid_refresh_token' => 'انتهت الجلسة. سجل الدخول مجدداً.',
        'forbidden' => 'هذا الإجراء غير متاح لحسابك حالياً.',
        _ => data['error']?['message']?.toString() ?? 'تعذر إتمام الطلب.',
      };
      throw ApiException(message, response.statusCode);
    }
    return data;
  }

  void _session(Map<String, dynamic> data) {
    accessToken = data['access_token'] as String;
    _refreshToken = data['refresh_token'] as String;
    user = data['user'] as Map<String, dynamic>;
  }

  Future<void> login(String email, String password) async {
    final data = await request(
      'POST',
      '/auth/login',
      body: {'email': email.trim(), 'password': password},
      authenticated: false,
    );
    _generation++;
    _session(data);
  }

  Future<void> _refresh() async {
    final generation = _generation;
    try {
      final data = await request(
        'POST',
        '/auth/refresh',
        body: {'refresh_token': _refreshToken},
        authenticated: false,
      );
      if (generation == _generation) _session(data);
    } on ApiException catch (error) {
      if (error.status == 401 && generation == _generation) clearSession();
      rethrow;
    }
  }

  void clearSession() {
    _generation++;
    accessToken = null;
    _refreshToken = null;
    user = null;
  }

  Future<void> logout() async {
    final token = _refreshToken;
    clearSession();
    try {
      await request(
        'POST',
        '/auth/logout',
        body: {'refresh_token': token},
        authenticated: false,
      );
    } on ApiException {
      /* Local session is cleared even offline. */
    }
  }

  Future<Map<String, dynamic>> upload(
    List<int> bytes,
    String filename,
    String purpose, {
    String? draft,
    bool mealPhoto = false,
    bool profilePhoto = false,
  }) async {
    if (bytes.length > 5 * 1024 * 1024) {
      throw const ApiException('الحد الأقصى للملف 5 ميجابايت.');
    }
    if (mealPhoto || profilePhoto) await request('GET', '/me');
    final req = http.MultipartRequest(
      'POST',
      Uri.parse(
        '$baseUrl${profilePhoto
            ? '/me/photo'
            : mealPhoto
            ? '/media'
            : '/registration/uploads'}',
      ),
    );
    if (mealPhoto || profilePhoto) {
      req.headers['Authorization'] = 'Bearer $accessToken';
    }
    req.fields['purpose'] = purpose;
    if (draft != null) req.headers['X-Registration-Draft'] = draft;
    final ext = filename.split('.').last.toLowerCase();
    req.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: filename,
        contentType: http.MediaType.parse(
          ext == 'pdf'
              ? 'application/pdf'
              : ext == 'png'
              ? 'image/png'
              : 'image/jpeg',
        ),
      ),
    );
    try {
      return decode(
        await http.Response.fromStream(
          await client
              .send(req)
              .timeout(
                requestTimeout < const Duration(seconds: 30)
                    ? const Duration(seconds: 30)
                    : requestTimeout,
              ),
        ),
      );
    } on TimeoutException {
      throw const ApiException('انتهت مهلة رفع الملف.');
    } on http.ClientException {
      throw const ApiException('تعذر رفع الملف.');
    }
  }

  Future<Uint8List> imageBytes(String id) async {
    try {
      var response = await client
          .get(
            Uri.parse('$baseUrl/media/$id'),
            headers: {'Authorization': 'Bearer $accessToken'},
          )
          .timeout(requestTimeout);
      if (response.statusCode == 401 && _refreshToken != null) {
        final refresh = _refreshing ??= _refresh();
        try {
          await refresh;
        } finally {
          if (identical(_refreshing, refresh)) _refreshing = null;
        }
        response = await client
            .get(
              Uri.parse('$baseUrl/media/$id'),
              headers: {'Authorization': 'Bearer $accessToken'},
            )
            .timeout(requestTimeout);
      }
      if (response.statusCode != 200) {
        decode(response);
        throw const ApiException('تعذر تحميل الصورة.');
      }
      return response.bodyBytes;
    } on TimeoutException {
      throw const ApiException('انتهت مهلة تحميل الصورة.');
    } on http.ClientException {
      throw const ApiException('تعذر تحميل الصورة.');
    }
  }
}
