import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mental_care/constants/app_colors.dart';
import 'package:mental_care/services/auth_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mental_care/providers/audio_data_provider.dart';

class RecordFinalScreen extends ConsumerStatefulWidget {
  final int? audioId;

  const RecordFinalScreen({super.key, this.audioId});

  @override
  ConsumerState<RecordFinalScreen> createState() => _RecordFinalScreenState();
}

class _RecordFinalScreenState extends ConsumerState<RecordFinalScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  // API 데이터 관련
  bool isLoading = true;
  String? errorMessage;
  Map<String, dynamic>? finalReport;
  List<Map<String, dynamic>> finalFeedbacks = [];
  String diaryTitle = '일기'; // 기본 제목

  @override
  void initState() {
    super.initState();

    // 애니메이션 컨트롤러 초기화
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _animationController.forward();

    // 최종 리포트 데이터 로드
    if (widget.audioId != null) {
      _loadFinalReport();
    } else {
      // audioId가 없으면 더미 데이터 사용
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadFinalReport() async {
    if (widget.audioId == null) return;

    try {
      print('[DEBUG] 최종 리포트 로드 시작, audioId: ${widget.audioId}');
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      // Riverpod Provider에서 제목 정보 먼저 시도
      String titleFromProvider = '일기';
      try {
        final audioData = ref.read(audioDataProvider.notifier).getAudioData(widget.audioId!);
        if (audioData != null) {
          titleFromProvider = audioData.title;
          print('[DEBUG] Riverpod 캐시에서 제목 가져옴: $titleFromProvider');
        } else {
          print('[DEBUG] Riverpod 캐시에 데이터 없음, 새로 로드하지 않고 API에서 확인');
        }
      } catch (e) {
        print('[DEBUG] Riverpod에서 제목 가져오기 실패: $e');
      }

      final report = await AuthService.getFinalReport(widget.audioId!);
      print('[DEBUG] 최종 리포트 로드 완료');

      // Riverpod에서 제목을 못 가져온 경우에만 API에서 추출
      if (titleFromProvider == '일기') {
        titleFromProvider = report['title'] ?? 
                           report['diaryTitle'] ?? 
                           report['audioTitle'] ?? 
                           '일기';
        print('[DEBUG] API에서 제목 추출: $titleFromProvider');
      }

      setState(() {
        finalReport = report;
        diaryTitle = titleFromProvider;

        if (report['finalFeedbacks'] != null) {
          finalFeedbacks = List<Map<String, dynamic>>.from(
            report['finalFeedbacks'],
          );
        } else {
          finalFeedbacks = [];
        }

        if (report['error'] != null) {
          errorMessage = report['error'];
        }

        isLoading = false;
      });
    } catch (e) {
      print('[DEBUG] 최종 리포트 로드 실패: $e');
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  Widget _buildFeedbackSection() {
    if (finalFeedbacks.isEmpty) {
      // 피드백이 없을 때
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.green.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.green.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              Icons.check_circle_outline,
              size: 48,
              color: Colors.green[600],
            ),
            const SizedBox(height: 16),
            Text(
              '훌륭해요!',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.green[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '분석 결과 특별한 피드백이 필요하지 않습니다.\n계속해서 좋은 말하기 습관을 유지해주세요!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey[700],
                height: 1.5,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 피드백 내용 헤더
          Text(
            '피드백 내용',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),

          // 동적으로 생성되는 피드백들
          ...finalFeedbacks.asMap().entries.map((entry) {
            final index = entry.key;
            final feedback = entry.value;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (index > 0) const SizedBox(height: 24),
                Text(
                  feedback['title'] ?? '피드백',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  feedback['content'] ?? '내용이 없습니다.',
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.grey[800],
                    height: 1.6,
                  ),
                ),
              ],
            );
          }).toList(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.neutral,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, color: Colors.black, size: 32),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/main');
            }
          },
        ),
        title: const Text(
          '최종 피드백',
          style: TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Column(
          children: [
            // 스크롤 가능한 메인 콘텐츠 영역
            Expanded(
              child: isLoading
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(color: AppColors.primary),
                          const SizedBox(height: 16),
                          Text(
                            '최종 피드백을 생성하고 있어요...',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    )
                  : errorMessage != null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            '피드백을 불러올 수 없습니다',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            errorMessage!,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[500],
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: _loadFinalReport,
                            child: const Text('다시 시도'),
                          ),
                        ],
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 32, 24, 100),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 일기 제목 섹션
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 10,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '일기',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey[600],
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  diaryTitle,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                            ),
                          ),

                          const SizedBox(height: 32),

                          // 피드백 내용 섹션
                          _buildFeedbackSection(),

                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
            ),

            // 하단 버튼
            Container(
              color: AppColors.neutral,
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
              child: Row(
                children: [
                  // 완료하기 버튼
                  Expanded(
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: Colors.grey[300]!),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: TextButton(
                        onPressed: () {
                          context.go('/main');
                        },
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        child: Text(
                          '완료하기',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey[600],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // 따라 말하기 버튼
                  Expanded(
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: () {
                          if (widget.audioId != null) {
                            context.push('/repeat?audioId=${widget.audioId}');
                          } else {
                            context.push('/repeat');
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          '따라 말하기',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
