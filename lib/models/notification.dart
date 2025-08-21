class NotificationModel {
  final int id;
  final String type;
  final String title;
  final String content;
  final bool isRead;
  final DateTime createdAt;
  final String? senderName;
  final int? senderId;

  NotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.content,
    required this.isRead,
    required this.createdAt,
    this.senderName,
    this.senderId,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'],
      type: json['type'],
      title: json['title'],
      content: json['content'],
      isRead: json['isRead'] ?? false,
      createdAt: DateTime.parse(json['createdAt']),
      senderName: json['senderName'],
      senderId: json['senderId'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'title': title,
      'content': content,
      'isRead': isRead,
      'createdAt': createdAt.toIso8601String(),
      'senderName': senderName,
      'senderId': senderId,
    };
  }
}

class NotificationResponse {
  final List<NotificationModel> content;
  final int totalElements;
  final int totalPages;
  final bool last;
  final bool first;
  final int number;
  final int size;

  NotificationResponse({
    required this.content,
    required this.totalElements,
    required this.totalPages,
    required this.last,
    required this.first,
    required this.number,
    required this.size,
  });

  factory NotificationResponse.fromJson(Map<String, dynamic> json) {
    return NotificationResponse(
      content: (json['content'] as List)
          .map((item) => NotificationModel.fromJson(item))
          .toList(),
      totalElements: json['totalElements'],
      totalPages: json['totalPages'],
      last: json['last'],
      first: json['first'],
      number: json['number'],
      size: json['size'],
    );
  }
}