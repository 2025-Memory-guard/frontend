import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'token_manager.dart';
import 'auth_service.dart';

class ApiService {
  static String get baseUrl => dotenv.env['BASE_SERVER_URL'] ?? '';
  
  static Future<Map<String, String>> _getHeaders() async {
    final accessToken = await TokenManager.getAccessToken();
    return {
      'Content-Type': 'application/json',
      if (accessToken != null) 'Authorization': 'Bearer $accessToken',
    };
  }
  
  static Future<http.Response> _handleRequest(
    Future<http.Response> Function() request,
  ) async {
    try {
      final response = await request();
      
      if (response.statusCode == 401) {
        // 토큰 갱신 시도
        try {
          await AuthService.reissueToken();
          // 갱신 성공 후 원래 요청 재시도
          return await request();
        } catch (e) {
          // 토큰 갱신 실패 - 로그인 필요
          await TokenManager.clearTokens();
          throw Exception('인증이 만료되었습니다. 다시 로그인해주세요.');
        }
      }
      
      return response;
    } catch (e) {
      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection refused')) {
        throw Exception('서버에 연결할 수 없습니다. 서버가 실행 중인지 확인해주세요.');
      }
      rethrow;
    }
  }
  
  static Future<http.Response> get(String endpoint) async {
    return _handleRequest(() async {
      final headers = await _getHeaders();
      return http.get(
        Uri.parse('$baseUrl$endpoint'),
        headers: headers,
      );
    });
  }
  
  static Future<http.Response> post(
    String endpoint, {
    Map<String, dynamic>? body,
  }) async {
    return _handleRequest(() async {
      final headers = await _getHeaders();
      return http.post(
        Uri.parse('$baseUrl$endpoint'),
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      );
    });
  }
  
  static Future<http.Response> put(
    String endpoint, {
    Map<String, dynamic>? body,
  }) async {
    return _handleRequest(() async {
      final headers = await _getHeaders();
      return http.put(
        Uri.parse('$baseUrl$endpoint'),
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      );
    });
  }
  
  static Future<http.Response> delete(String endpoint) async {
    return _handleRequest(() async {
      final headers = await _getHeaders();
      return http.delete(
        Uri.parse('$baseUrl$endpoint'),
        headers: headers,
      );
    });
  }
  
  static Future<http.Response> patch(
    String endpoint, {
    Map<String, dynamic>? body,
  }) async {
    return _handleRequest(() async {
      final headers = await _getHeaders();
      return http.patch(
        Uri.parse('$baseUrl$endpoint'),
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      );
    });
  }
}