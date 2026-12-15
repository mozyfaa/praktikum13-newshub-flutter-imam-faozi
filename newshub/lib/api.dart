import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

typedef Json = Map<String, dynamic>;

int number(Object? x) => int.tryParse('$x') ?? 0;

String str(Object? x) => x?.toString() ?? '';

class Api {
  static const _customBase = String.fromEnvironment('API_URL');

  /// Menentukan URL API sesuai target platform (Android Emulator memakai 10.0.2.2).
  static String get base {
    if (_customBase.isNotEmpty) return _customBase;
    final host = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : 'localhost';
    return 'http://$host/newshub_api/index.php';
  }

  final http.Client Function() _clientFactory;
  String? token;
  Json? user;

  Api({http.Client Function()? clientFactory})
      : _clientFactory = clientFactory ?? http.Client.new;

  String get role => str(user?['role']);
  bool get member => role == 'member';
  bool get admin => role == 'admin';

  Future<Json> request(
    String method,
    String action, {
    int? id,
    Json? body,
  }) async {
    final uri = Uri.parse(base).replace(
      queryParameters: {
        'action': action,
        if (id != null) 'id': '$id',
      },
    );
    final req = http.Request(method, uri);
    req.headers['Accept'] = 'application/json';
    if (token != null) req.headers['X-Auth-Token'] = token!;
    if (body != null) {
      req.headers['Content-Type'] = 'application/json';
      req.body = jsonEncode(body);
    }

    final client = _clientFactory();
    final http.Response res;
    try {
      final streamed = await client.send(req).timeout(const Duration(seconds: 15));
      res = await http.Response.fromStream(streamed)
          .timeout(const Duration(seconds: 15));
    } finally {
      client.close();
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      throw Exception('Respons bukan JSON. Periksa URL dan PHP.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Respons tidak valid');
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('HTTP ${res.statusCode}: ${decoded['message']}');
    }
    return decoded;
  }

  Future<List<Json>> list(String action, {int? id}) async {
    final r = await request('GET', action, id: id);
    return (r['data'] as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<Json> detail(int id) async =>
      Map<String, dynamic>.from((await request('GET', 'articles', id: id))['data'] as Map);

  Future<void> login(String email, String password) async {
    final r = await request(
      'POST',
      'login',
      body: {'email': email, 'password': password},
    );
    user = Map<String, dynamic>.from(r['user'] as Map);
    token = r['token'] as String;
  }

  Future<void> register(String name, String email, String password) async {
    await request(
      'POST',
      'register',
      body: {'name': name, 'email': email, 'password': password},
    );
  }

  Future<void> logout() async {
    try {
      await request('POST', 'logout');
    } finally {
      token = null;
      user = null;
    }
  }
}

final api = Api();
