class HomeData {
  final int consecutiveRecordingDays;
  final List<String> weeklyStamps;
  final List<DiaryItem> diaryList;

  HomeData({
    required this.consecutiveRecordingDays,
    required this.weeklyStamps,
    required this.diaryList,
  });

  factory HomeData.fromJson(Map<String, dynamic> json) {
    return HomeData(
      consecutiveRecordingDays: json['consecutiveRecordingDays'] ?? 0,
      weeklyStamps: List<String>.from(json['weeklyStamps'] ?? []),
      diaryList: (json['diaryList'] as List? ?? [])
          .map((item) => DiaryItem.fromJson(item))
          .toList(),
    );
  }
}

class DiaryItem {
  final int audioId;
  final String title;
  final int duration;

  DiaryItem({
    required this.audioId,
    required this.title,
    required this.duration,
  });

  factory DiaryItem.fromJson(Map<String, dynamic> json) {
    return DiaryItem(
      audioId: json['audioId'],
      title: json['title'],
      duration: json['duration'],
    );
  }
}