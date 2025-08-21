import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mental_care/constants/app_colors.dart';
import 'package:mental_care/services/auth_service.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mental_care/providers/audio_data_provider.dart';
import 'dart:io';

// 간단한 상태 관리 클래스
class AudioDataManager {
  static final AudioDataManager _instance = AudioDataManager._internal();
  factory AudioDataManager() => _instance;
  AudioDataManager._internal();

  final Map<int, String> _diaryTitles = {};

  void setDiaryTitle(int audioId, String title) {
    _diaryTitles[audioId] = title;
  }

  String? getDiaryTitle(int audioId) {
    return _diaryTitles[audioId];
  }

  void clear() {
    _diaryTitles.clear();
  }
}

class RepeatScreen extends StatefulWidget {
  final String questionText;
  final int currentIndex;
  final int totalCount;
  final Function(bool)? onRecordingStateChanged; // 녹음 상태 변경 콜백
  final String? diaryTitle; // 일기 제목 추가

  const RepeatScreen({
    super.key,
    required this.questionText,
    this.currentIndex = 1,
    this.totalCount = 5,
    this.onRecordingStateChanged,
    this.diaryTitle,
  });

  @override
  State<RepeatScreen> createState() => _RepeatScreenState();
}

class _RepeatScreenState extends State<RepeatScreen> {
  bool isRecording = false;
  bool isRecordingComplete = false;
  bool showCheckIcon = false; // 체크 아이콘 표시 여부

  @override
  void initState() {
    super.initState();
    // 새로운 문제에서는 녹음 상태 초기화
    isRecordingComplete = false;
    showCheckIcon = false;
  }

  @override
  void didUpdateWidget(RepeatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 새로운 문장으로 변경될 때 상태 초기화
    if (oldWidget.questionText != widget.questionText) {
      setState(() {
        isRecordingComplete = false;
        showCheckIcon = false;
      });
      // 상위 위젯에도 상태 초기화 알림
      widget.onRecordingStateChanged?.call(false);
    }
  }

  void _startRecording() {
    // 새로운 녹음 시작 시 체크 아이콘 숨기기
    setState(() {
      showCheckIcon = false;
    });
    _showRecordingBottomSheet();
  }

  void _showRecordingBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _RecordingBottomSheet(
        questionText: widget.questionText,
        onComplete: () {
          setState(() {
            isRecordingComplete = true;
            showCheckIcon = true; // 녹음 완료 시 체크 아이콘 표시
          });
          // 상위 위젯에 녹음 완료 상태 알림
          widget.onRecordingStateChanged?.call(true);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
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
          '따라 말하기',
          style: TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Progress indicator
            SizedBox(
              height: 4,
              child: LinearProgressIndicator(
                value: widget.currentIndex / widget.totalCount,
                backgroundColor: Colors.grey[200],
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.primary,
                ),
              ),
            ),
            // Page counter
            Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 24, top: 12),
              child: Text(
                '${widget.currentIndex}/${widget.totalCount}',
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: MediaQuery.of(context).size.height - 120,
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 40),
                        // 일기 제목 표시 (있을 경우)
                        if (widget.diaryTitle != null) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.blue[50],
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.blue[200]!),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  '일기',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  widget.diaryTitle!,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 32),
                        ],
                        const Text(
                          '아래 문장을 따라 말해보세요',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 40),
                        // Question card
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.grey[50],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              Text(
                                '교정된 문장',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                widget.questionText,
                                style: const TextStyle(fontSize: 16, height: 1.5),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 60),
                        // Instruction text
                        Text(
                          isRecordingComplete
                              ? '녹음이 완료되었어요! 다시 녹음하려면 버튼을 눌러주세요.'
                              : '아래 버튼을 눌러 녹음을 시작해보세요',
                          style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                        ),
                        const SizedBox(height: 40),
                        // Microphone button
                        GestureDetector(
                          onTap: _startRecording, // 항상 녹음 가능하도록 변경
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 180,
                            height: 180,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isRecordingComplete
                                  ? Colors.blue[500] // 완료 후에도 다시 녹음 가능함을 나타내는 파란색
                                  : Colors.grey[300],
                            ),
                            child: Center(
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Icon(
                                    Icons.mic,
                                    size: 60,
                                    color: Colors.white,
                                  ),
                                  if (showCheckIcon)
                                    Positioned(
                                      bottom: 10,
                                      right: 10,
                                      child: Container(
                                        width: 24,
                                        height: 24,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.green,
                                        ),
                                        child: const Icon(
                                          Icons.check,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 녹음용 바텀시트 위젯
class _RecordingBottomSheet extends StatefulWidget {
  final String questionText;
  final VoidCallback onComplete;

  const _RecordingBottomSheet({
    required this.questionText,
    required this.onComplete,
  });

  @override
  State<_RecordingBottomSheet> createState() => _RecordingBottomSheetState();
}

class _RecordingBottomSheetState extends State<_RecordingBottomSheet>
    with TickerProviderStateMixin {
  bool isRecording = false;
  bool isComplete = false;
  bool isAnalyzing = false;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  late AudioRecorder _audioRecorder;
  String? _audioPath;
  String? _errorMessage;
  Map<String, dynamic>? _evaluationResult;
  int _failureCount = 0; // 실패 횟수 추적

  @override
  void initState() {
    super.initState();
    _audioRecorder = AudioRecorder();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _audioRecorder.dispose();
    super.dispose();
  }

  void _toggleRecording() async {
    if (!isRecording) {
      await _startRecording();
    } else {
      await _stopRecording();
    }
  }

  Future<void> _startRecording() async {
    try {
      if (await _audioRecorder.hasPermission()) {
        final directory = await getTemporaryDirectory();
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        _audioPath = '${directory.path}/recording_$timestamp.m4a';

        await _audioRecorder.start(
          const RecordConfig(
            encoder: AudioEncoder.aacLc,
            bitRate: 128000,
            sampleRate: 44100,
          ),
          path: _audioPath!,
        );

        setState(() {
          isRecording = true;
          _errorMessage = null;
        });

        _pulseController.repeat(reverse: true);
      } else {
        setState(() {
          _errorMessage = '마이크 권한이 필요합니다.';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = '녹음을 시작할 수 없습니다: $e';
      });
    }
  }

  Future<void> _stopRecording() async {
    try {
      await _audioRecorder.stop();
      _pulseController.stop();
      _pulseController.reset();

      setState(() {
        isRecording = false;
        isAnalyzing = true;
      });

      // API 호출
      await _submitSpeakingEvaluation();
    } catch (e) {
      setState(() {
        isRecording = false;
        _errorMessage = '녹음을 저장할 수 없습니다: $e';
      });
    }
  }

  Future<void> _submitSpeakingEvaluation() async {
    if (_audioPath == null) {
      setState(() {
        _errorMessage = '녹음 파일이 없습니다.';
        isAnalyzing = false;
      });
      return;
    }

    try {
      final result = await AuthService.submitSpeakingSentence(
        _audioPath!,
        widget.questionText,
      );

      print('[DEBUG] 따라 말하기 결과: $result');

      // 점수 확인 (synchronization 점수)
      final score = result['synchronization']?.toDouble() ?? 0.0;
      final isPassed = score >= 80.0;

      setState(() {
        isAnalyzing = false;
        isComplete = isPassed;
        _evaluationResult = result;

        if (!isPassed) {
          _failureCount++; // 실패 횟수 증가
          
          if (_failureCount >= 2) {
            _errorMessage = '수고했어요! 다음 문장으로 넘어갈게요 😊 ($_failureCount번째 시도)';
          } else {
            _errorMessage =
                '점수가 부족합니다. 다시 시도해보세요. (점수: ${score.toStringAsFixed(1)}/100, $_failureCount번째 시도)';
          }
        }
      });

      // 80점 이상 성공 시 자동으로 다음 문장으로 넘어가기
      if (isPassed) {
        // 2초 후 자동으로 바텀시트 닫고 다음 문장으로 진행
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) {
            widget.onComplete();
            Navigator.of(context).pop();
          }
        });
      } 
      // 2번 실패 시에도 자동으로 다음 문장으로 넘어가기
      else if (_failureCount >= 2) {
        // 3초 후 자동으로 바텀시트 닫고 다음 문장으로 진행
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) {
            widget.onComplete();
            Navigator.of(context).pop();
          }
        });
      }
    } catch (e) {
      print('[DEBUG] 따라 말하기 API 호출 실패: $e');
      setState(() {
        isAnalyzing = false;
        _errorMessage = '평가에 실패했습니다: $e';
      });
    }
  }

  void _closeBottomSheet() {
    if (isComplete) {
      widget.onComplete();
    }
    Navigator.of(context).pop();
  }

  Widget _buildEvaluationResults() {
    if (_evaluationResult == null) return const SizedBox();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.assessment, size: 20, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                '평가 결과',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[800],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 따라 말하기 점수 표시
          if (_evaluationResult!['synchronization'] != null) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: (_evaluationResult!['synchronization'] >= 80)
                      ? Colors.green.withValues(alpha: 0.3)
                      : Colors.red.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    (_evaluationResult!['synchronization'] >= 80)
                        ? Icons.check_circle
                        : Icons.error,
                    color: (_evaluationResult!['synchronization'] >= 80)
                        ? Colors.green
                        : Colors.red,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '따라 말하기 점수',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_evaluationResult!['synchronization'].toStringAsFixed(1)}/100',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: (_evaluationResult!['synchronization'] >= 80)
                                ? Colors.green
                                : Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // 피드백 메시지 표시
          if (_evaluationResult!['feedback'] != null) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '피드백',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _evaluationResult!['feedback'].toString(),
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[700],
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // 기타 결과 정보 표시
          if (_evaluationResult!['score'] != null) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.score, color: Colors.grey[600], size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '점수',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_evaluationResult!['score']}/100',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[800],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          // 재시도 버튼 (점수가 80 미만이고 2번째 실패가 아닐 때)
          if (_evaluationResult!['synchronization'] != null &&
              _evaluationResult!['synchronization'] < 80 &&
              _failureCount < 2) ...[
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  // 재시도 - 상태 초기화
                  setState(() {
                    isRecording = false;
                    isComplete = false;
                    isAnalyzing = false;
                    _errorMessage = null;
                    _evaluationResult = null;
                    _audioPath = null;
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.refresh, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      '다시 시도',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.5,
      minChildSize: 0.3,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: Column(
            children: [
              // 상단 핸들
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // X 버튼
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: _closeBottomSheet,
                  icon: const Icon(Icons.close, size: 24),
                  padding: const EdgeInsets.only(left: 20, top: 8),
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      const SizedBox(height: 20),
                      // 상태 텍스트
                      if (_errorMessage != null)
                        Text(
                          _errorMessage!,
                          style: const TextStyle(fontSize: 14, color: Colors.red),
                          textAlign: TextAlign.center,
                        )
                      else if (isAnalyzing)
                        Text(
                          '결과 분석 중이에요 • • •',
                          style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                        )
                      else if (isComplete)
                        Text(
                          '완벽해요!',
                          style: TextStyle(
                            fontSize: 16,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      const SizedBox(height: 40),

                      // 문장 텍스트
                      Text(
                        widget.questionText,
                        style: const TextStyle(
                          fontSize: 18,
                          height: 1.5,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),

                      const SizedBox(height: 60),

                      // 마이크 버튼
                      GestureDetector(
                        onTap: isAnalyzing ? null : _toggleRecording,
                        child: AnimatedBuilder(
                          animation: _pulseAnimation,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: isRecording ? _pulseAnimation.value : 1.0,
                              child: Container(
                                width: 120,
                                height: 120,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _errorMessage != null
                                      ? (_failureCount >= 2 ? Colors.orange[500] : Colors.red[400])
                                      : isComplete
                                      ? Colors.green[500]
                                      : isAnalyzing
                                      ? Colors.grey[400]
                                      : isRecording
                                      ? AppColors.primary
                                      : AppColors.primary,
                                ),
                                child: Center(
                                  child: isAnalyzing
                                      ? const CircularProgressIndicator(
                                          color: Colors.white,
                                        )
                                      : Icon(
                                          _errorMessage != null
                                              ? (_failureCount >= 2 ? Icons.arrow_forward : Icons.error)
                                              : isComplete
                                              ? Icons.check
                                              : Icons.mic,
                                          size: 48,
                                          color: Colors.white,
                                        ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: 40),

                      // 설명 텍스트
                      Text(
                        _errorMessage != null
                            ? '다시 시도해보세요'
                            : isAnalyzing
                            ? '음성을 분석하고 있습니다...'
                            : isComplete
                            ? '녹음이 완료되었습니다!'
                            : isRecording
                            ? '녹음 중입니다...'
                            : '버튼을 눌러 녹음을 시작하세요',
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                        textAlign: TextAlign.center,
                      ),

                      // 평가 결과 표시
                      if (_evaluationResult != null) ...[
                        const SizedBox(height: 30),
                        _buildEvaluationResults(),
                      ],

                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// 다중 질문을 관리하는 화면
class RepeatFlowScreen extends ConsumerStatefulWidget {
  final int? audioId;

  const RepeatFlowScreen({super.key, this.audioId});

  @override
  ConsumerState<RepeatFlowScreen> createState() => _RepeatFlowScreenState();
}

class _RepeatFlowScreenState extends ConsumerState<RepeatFlowScreen> {
  int currentIndex = 0;
  bool isLoading = true;
  String? errorMessage;
  List<String> questions = [];
  bool currentQuestionRecordingComplete = false; // 현재 문제의 녹음 완료 상태
  String diaryTitle = '일기'; // 일기 제목

  @override
  void initState() {
    super.initState();
    _loadFeedbackQuestions();
  }

  Future<void> _loadFeedbackQuestions() async {
    if (widget.audioId == null) {
      // audioId가 없으면 빈 배열 (축하 메시지 표시)
      setState(() {
        questions = [];
        isLoading = false;
      });
      return;
    }

    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      // Riverpod Provider를 사용하여 데이터 로드
      final audioData = await ref.read(audioDataProvider.notifier).loadAudioData(widget.audioId!);

      setState(() {
        // Provider에서 가져온 데이터 사용
        questions = audioData.suggestions;
        diaryTitle = audioData.title;
        isLoading = false;
      });

      print('[DEBUG] Riverpod - 따라 말하기 문장 ${questions.length}개 로드 완료');
    } catch (e) {
      print('[DEBUG] Riverpod - 피드백 데이터 로드 실패: $e');
      setState(() {
        // 에러가 발생해도 빈 배열로 설정 (축하 메시지 표시)
        questions = [];
        errorMessage = null; // 에러 메시지 표시하지 않음
        isLoading = false;
      });
    }
  }

  void _nextQuestion([bool isAutomatic = false]) {
    // 수동 진행일 때만 녹음 완료 상태 체크
    if (!isAutomatic && !currentQuestionRecordingComplete) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('먼저 녹음을 완료해주세요!'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (currentIndex < questions.length - 1) {
      setState(() {
        currentIndex++;
        // 다음 문제로 넘어갈 때 녹음 완료 상태 초기화
        currentQuestionRecordingComplete = false;
      });
    } else {
      // 모든 질문 완료
      _showCompletionDialog();
    }
  }

  void _previousQuestion() {
    if (currentIndex > 0) {
      setState(() {
        currentIndex--;
        // 이전 문제로 돌아갈 때도 녹음 완료 상태 초기화
        currentQuestionRecordingComplete = false;
      });
    }
  }

  void _showCompletionDialog() async {
    // 따라말하기 완료 API 호출
    if (widget.audioId != null) {
      try {
        await AuthService.completeSpeechPractice(widget.audioId!);
        print('[DEBUG] 따라말하기 완료 API 호출 성공');
      } catch (e) {
        print('[DEBUG] 따라말하기 완료 API 호출 실패: $e');
        // API 실패해도 다음 화면으로 진행
      }
    }
    
    // 완료 시 새로운 최종 화면으로 이동
    if (mounted) {
      context.go('/record-real-final');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppColors.primary),
                  const SizedBox(height: 16),
                  Text(
                    '따라 말하기 문장을 준비하고 있어요...',
                    style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                  ),
                ],
              ),
            )
          : questions.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 80,
                    color: Colors.green[500],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    '훌륭해요!',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.green[700],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '교정할 문장이 없어서\n따라 말하기 연습이 필요하지 않아요',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  Container(
                    padding: const EdgeInsets.all(20),
                    margin: const EdgeInsets.symmetric(horizontal: 40),
                    decoration: BoxDecoration(
                      color: Colors.green[50],
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.green[200]!),
                    ),
                    child: Text(
                      '이미 올바른 발음과 표현을\n사용하고 계시네요! 👏',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.green[700],
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 40),
                  ElevatedButton(
                    onPressed: () async {
                      // 따라말하기 문장이 없어도 완료 API 호출
                      if (widget.audioId != null) {
                        try {
                          await AuthService.completeSpeechPractice(widget.audioId!);
                          print('[DEBUG] 따라말하기 완료 API 호출 성공 (문장 없음)');
                        } catch (e) {
                          print('[DEBUG] 따라말하기 완료 API 호출 실패 (문장 없음): $e');
                        }
                      }
                      if (mounted) {
                        context.go('/main');
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      '메인으로 돌아가기',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: RepeatScreen(
                    key: ValueKey(currentIndex), // 각 문장마다 고유한 key 설정
                    questionText: questions[currentIndex],
                    currentIndex: currentIndex + 1,
                    totalCount: questions.length,
                    diaryTitle: diaryTitle, // 제목 전달
                    onRecordingStateChanged: (bool isComplete) {
                      setState(() {
                        currentQuestionRecordingComplete = isComplete;
                      });
                      
                      // 녹음 완료 시 자동으로 다음 문장으로 진행
                      if (isComplete) {
                        Future.delayed(const Duration(milliseconds: 500), () {
                          if (mounted) {
                            _nextQuestion(true); // 자동 진행 표시
                          }
                        });
                      }
                    },
                  ),
                ),
                // Navigation buttons
                Container(
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    children: [
                      if (currentIndex > 0)
                        Expanded(
                          child: TextButton(
                            onPressed: _previousQuestion,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(color: Colors.grey[300]!),
                              ),
                            ),
                            child: const Text(
                              '이전',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                        ),
                      if (currentIndex > 0) const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _nextQuestion,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            currentIndex < questions.length - 1 ? '다음' : '완료',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
