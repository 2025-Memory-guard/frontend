import 'dart:convert';
import '../models/notification.dart';
import 'api_service.dart';

class NotificationService {
  static Future<NotificationResponse> getNotifications({
    String type = 'NUDGE',
    bool sentOnly = true,
    int page = 0,
    int size = 20,
  }) async {
    try {
      final queryParams = {
        'type': type,
        'sentOnly': sentOnly.toString(),
        'page': page.toString(),
        'size': size.toString(),
      };
      
      final queryString = queryParams.entries
          .map((e) => '${e.key}=${e.value}')
          .join('&');
      
      final response = await ApiService.get('/api/v1/notifications?$queryString');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return NotificationResponse.fromJson(data);
      } else {
        throw Exception('알림을 불러오는데 실패했습니다.');
      }
    } catch (e) {
      throw Exception('알림을 불러오는데 실패했습니다: $e');
    }
  }
  
  static Future<void> markAsRead(int notificationId) async {
    try {
      final response = await ApiService.patch(
        '/api/v1/notifications/$notificationId/read',
      );
      
      if (response.statusCode != 200) {
        throw Exception('알림 읽음 처리에 실패했습니다.');
      }
    } catch (e) {
      throw Exception('알림 읽음 처리에 실패했습니다: $e');
    }
  }
  
  static Future<void> markAllAsRead() async {
    try {
      final response = await ApiService.patch(
        '/api/v1/notifications/read-all',
      );
      
      if (response.statusCode != 200) {
        throw Exception('전체 알림 읽음 처리에 실패했습니다.');
      }
    } catch (e) {
      throw Exception('전체 알림 읽음 처리에 실패했습니다: $e');
    }
  }
}