import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mental_care/services/auth_service.dart';

// Audio 데이터 모델
class AudioData {
  final int audioId;
  final String title;
  final Map<String, dynamic> details;
  final Map<String, dynamic> feedback;
  final List<String> suggestions;
  final List<CorrectionFeedback> correctionFeedbacks;

  AudioData({
    required this.audioId,
    required this.title,
    required this.details,
    required this.feedback,
    required this.suggestions,
    required this.correctionFeedbacks,
  });
}

// CorrectionFeedback 모델 (record_fix_screen에서 사용하는 것과 동일)
class CorrectionFeedback {
  final String category;
  final String comment;
  final String? exampleOriginal;
  final String? exampleSuggestion;

  CorrectionFeedback({
    required this.category,
    required this.comment,
    this.exampleOriginal,
    this.exampleSuggestion,
  });
}

// AudioData를 관리하는 Notifier
class AudioDataNotifier extends StateNotifier<Map<int, AudioData>> {
  AudioDataNotifier() : super({});

  // 특정 audioId의 데이터를 로드
  Future<AudioData> loadAudioData(int audioId) async {
    // 이미 캐시에 있다면 반환
    if (state.containsKey(audioId)) {
      return state[audioId]!;
    }

    try {
      // 정확한 순서로 API 호출 (중요!)
      print('[DEBUG] AudioDataProvider - getAudioDetails 호출');
      final details = await AuthService.getAudioDetails(audioId);
      
      print('[DEBUG] AudioDataProvider - getSentenceFeedback 호출');
      final feedback = await AuthService.getSentenceFeedback(audioId);

      // 제목 추출
      final title = details['title']?.toString() ?? '일기';

      // suggestion 추출
      final suggestions = <String>[];
      final correctionFeedbacks = <CorrectionFeedback>[];

      if (feedback['feedbacks'] != null && 
          feedback['feedbacks']['linguistic_feedback'] != null) {
        final linguisticFeedback = feedback['feedbacks']['linguistic_feedback'] as List;
        
        for (var item in linguisticFeedback) {
          // suggestion 리스트에 추가
          if (item['example_suggestion'] != null) {
            suggestions.add(item['example_suggestion'].toString());
          }
          
          // CorrectionFeedback 리스트에 추가
          correctionFeedbacks.add(CorrectionFeedback(
            category: item['category'] ?? '',
            comment: item['comment'] ?? '',
            exampleOriginal: item['example_original'],
            exampleSuggestion: item['example_suggestion'],
          ));
        }
      }

      // AudioData 생성
      final audioData = AudioData(
        audioId: audioId,
        title: title,
        details: details,
        feedback: feedback,
        suggestions: suggestions,
        correctionFeedbacks: correctionFeedbacks,
      );

      // 상태에 저장
      state = {...state, audioId: audioData};
      
      print('[DEBUG] AudioDataProvider - 데이터 로드 완료: ${suggestions.length}개 suggestion');
      
      return audioData;
    } catch (e) {
      print('[DEBUG] AudioDataProvider - 데이터 로드 실패: $e');
      rethrow;
    }
  }

  // 특정 audioId의 데이터 가져오기 (캐시에서만)
  AudioData? getAudioData(int audioId) {
    return state[audioId];
  }

  // 캐시 클리어
  void clearCache() {
    state = {};
  }
}

// Provider 인스턴스
final audioDataProvider = StateNotifierProvider<AudioDataNotifier, Map<int, AudioData>>((ref) {
  return AudioDataNotifier();
});

// 특정 audioId의 데이터를 가져오는 Provider
final audioDataFutureProvider = FutureProvider.family<AudioData, int>((ref, audioId) async {
  final notifier = ref.read(audioDataProvider.notifier);
  return await notifier.loadAudioData(audioId);
});