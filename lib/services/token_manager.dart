import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenManager {
  static const _storage = FlutterSecureStorage();
  
  static const String _refreshTokenKey = 'refresh_token';
  static const String _accessTokenKey = 'access_token';
  static const String _userTypeKey = 'user_type';
  static const String _userIdKey = 'user_id';
  static const String _usernameKey = 'username';
  static const String _autoLoginKey = 'auto_login';
  
  static String? _accessToken;
  static String? _refreshToken;
  
  static Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    String? userType,
    String? userId,
    String? username,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    
    await _storage.write(key: _accessTokenKey, value: accessToken);
    await _storage.write(key: _refreshTokenKey, value: refreshToken);
    
    if (userType != null) {
      await _storage.write(key: _userTypeKey, value: userType);
    }
    if (userId != null) {
      await _storage.write(key: _userIdKey, value: userId);
    }
    if (username != null) {
      await _storage.write(key: _usernameKey, value: username);
    }
  }
  
  static Future<void> saveAccessToken(String accessToken) async {
    _accessToken = accessToken;
    await _storage.write(key: _accessTokenKey, value: accessToken);
  }
  
  static Future<String?> getAccessToken() async {
    _accessToken ??= await _storage.read(key: _accessTokenKey);
    return _accessToken;
  }
  
  static Future<String?> getRefreshToken() async {
    _refreshToken ??= await _storage.read(key: _refreshTokenKey);
    return _refreshToken;
  }
  
  static Future<Map<String, String?>> getUserInfo() async {
    final userType = await _storage.read(key: _userTypeKey);
    final userId = await _storage.read(key: _userIdKey);
    final username = await _storage.read(key: _usernameKey);
    
    return {
      'userType': userType,
      'userId': userId,
      'username': username,
    };
  }
  
  // 임시로 사용자 정보를 업데이트하는 메서드
  static Future<void> updateUserInfo({
    String? userType,
    String? username,
  }) async {
    if (userType != null) {
      await _storage.write(key: _userTypeKey, value: userType);
    }
    if (username != null) {
      await _storage.write(key: _usernameKey, value: username);
    }
  }
  
  static Future<void> setAutoLogin(bool enabled) async {
    await _storage.write(key: _autoLoginKey, value: enabled.toString());
  }
  
  static Future<bool> getAutoLogin() async {
    final value = await _storage.read(key: _autoLoginKey);
    return value == 'true';
  }
  
  static Future<bool> hasRefreshToken() async {
    final token = await getRefreshToken();
    return token != null && token.isNotEmpty;
  }
  
  static Future<void> clearTokens() async {
    _accessToken = null;
    _refreshToken = null;
    await _storage.deleteAll();
  }
  
  static String? extractRefreshTokenFromCookie(String? cookie) {
    if (cookie == null) return null;
    
    final cookies = cookie.split(';');
    for (final c in cookies) {
      final parts = c.trim().split('=');
      if (parts.length == 2 && parts[0] == 'refreshToken') {
        return parts[1];
      }
    }
    return cookie;
  }
  
  static String formatCookieForRequest(String refreshToken) {
    if (refreshToken.contains('refreshToken=')) {
      return refreshToken;
    }
    return 'refreshToken=$refreshToken';
  }
}