class AnalysisReport {
  final double speakingRate;
  final double utteranceVolume;
  final double avgSilenceDuration;
  final double vocabularyAccuracy;
  final double fillerFrequency;
  final double repetitionRatio;
  final double dementiaProbability;
  final double avgRecordingTime;
  final int attendanceRate;
  final double avgScore;

  AnalysisReport({
    required this.speakingRate,
    required this.utteranceVolume,
    required this.avgSilenceDuration,
    required this.vocabularyAccuracy,
    required this.fillerFrequency,
    required this.repetitionRatio,
    required this.dementiaProbability,
    required this.avgRecordingTime,
    required this.attendanceRate,
    required this.avgScore,
  });

  factory AnalysisReport.fromJson(Map<String, dynamic> json) {
    return AnalysisReport(
      speakingRate: (json['speakingRate'] as num?)?.toDouble() ?? 0.0,
      utteranceVolume: (json['utteranceVolume'] as num?)?.toDouble() ?? 0.0,
      avgSilenceDuration: (json['avgSilenceDuration'] as num?)?.toDouble() ?? 0.0,
      vocabularyAccuracy: (json['vocabularyAccuracy'] as num?)?.toDouble() ?? 0.0,
      fillerFrequency: (json['fillerFrequency'] as num?)?.toDouble() ?? 0.0,
      repetitionRatio: (json['repetitionRatio'] as num?)?.toDouble() ?? 0.0,
      dementiaProbability: (json['dementiaProbability'] as num?)?.toDouble() ?? 0.0,
      avgRecordingTime: (json['avgRecordingTime'] as num?)?.toDouble() ?? 0.0,
      attendanceRate: (json['attendanceRate'] as num?)?.toInt() ?? 0,
      avgScore: (json['avgScore'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'speakingRate': speakingRate,
      'utteranceVolume': utteranceVolume,
      'avgSilenceDuration': avgSilenceDuration,
      'vocabularyAccuracy': vocabularyAccuracy,
      'fillerFrequency': fillerFrequency,
      'repetitionRatio': repetitionRatio,
      'dementiaProbability': dementiaProbability,
      'avgRecordingTime': avgRecordingTime,
      'attendanceRate': attendanceRate,
      'avgScore': avgScore,
    };
  }

  String get formattedRecordingTime {
    final minutes = (avgRecordingTime ~/ 60);
    final seconds = (avgRecordingTime % 60).toInt();
    return '${minutes}분 ${seconds}초';
  }

  String get riskLevel {
    if (dementiaProbability < 30) {
      return '안정단계';
    } else if (dementiaProbability < 60) {
      return '주의단계';
    } else {
      return '위험단계';
    }
  }

  String get attendanceString {
    return '${attendanceRate}회 / 7일';
  }
}