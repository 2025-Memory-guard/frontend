import 'package:flutter/material.dart';
import '../models/notification.dart';
import '../services/notification_service.dart';

class NotificationProvider extends ChangeNotifier {
  List<NotificationModel> _notifications = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _currentPage = 0;
  final int _pageSize = 20;
  String? _error;
  
  List<NotificationModel> get notifications => _notifications;
  bool get isLoading => _isLoading;
  bool get hasMore => _hasMore;
  String? get error => _error;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;
  
  Future<void> loadNotifications({bool refresh = false}) async {
    if (_isLoading) return;
    
    if (refresh) {
      _currentPage = 0;
      _notifications = [];
      _hasMore = true;
    }
    
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      final response = await NotificationService.getNotifications(
        page: _currentPage,
        size: _pageSize,
      );
      
      if (refresh) {
        _notifications = response.content;
      } else {
        _notifications.addAll(response.content);
      }
      
      _hasMore = !response.last;
      _currentPage++;
      
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  Future<void> markAsRead(int notificationId) async {
    try {
      await NotificationService.markAsRead(notificationId);
      
      final index = _notifications.indexWhere((n) => n.id == notificationId);
      if (index != -1) {
        _notifications[index] = NotificationModel(
          id: _notifications[index].id,
          type: _notifications[index].type,
          title: _notifications[index].title,
          content: _notifications[index].content,
          isRead: true,
          createdAt: _notifications[index].createdAt,
          senderName: _notifications[index].senderName,
          senderId: _notifications[index].senderId,
        );
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }
  
  Future<void> markAllAsRead() async {
    try {
      await NotificationService.markAllAsRead();
      
      _notifications = _notifications.map((n) => NotificationModel(
        id: n.id,
        type: n.type,
        title: n.title,
        content: n.content,
        isRead: true,
        createdAt: n.createdAt,
        senderName: n.senderName,
        senderId: n.senderId,
      )).toList();
      
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }
  
  void clearError() {
    _error = null;
    notifyListeners();
  }
}