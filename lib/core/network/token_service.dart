import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenService {
  static final TokenService _instance = TokenService._internal();
  factory TokenService() => _instance;
  TokenService._internal();

  static const _refreshTokenKey = 'vegham_refresh_token';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  String? _accessToken;
  String? _refreshToken;

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;

  Future<void> updateTokens(String? access, String? refresh) async {
    _accessToken = access;
    _refreshToken = refresh;
    if (refresh != null && refresh.isNotEmpty) {
      await _storage.write(key: _refreshTokenKey, value: refresh);
    }
  }

  Future<String?> loadRefreshToken() async {
    _refreshToken ??= await _storage.read(key: _refreshTokenKey);
    return _refreshToken;
  }

  Future<String?> refreshTokenApi() async {
    return _accessToken;
  }

  Future<void> clearTokens() async {
    _accessToken = null;
    _refreshToken = null;
    await _storage.delete(key: _refreshTokenKey);
  }
}
