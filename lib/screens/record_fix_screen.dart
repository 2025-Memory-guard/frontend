import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mental_care/constants/app_colors.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:mental_care/services/auth_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mental_care/providers/audio_data_provider.dart';
import 'dart:async';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

class RecordFixScreen extends ConsumerStatefulWidget {
  final int? audioId;
  
  const RecordFixScreen({super.key, this.audioId});

  @override
  ConsumerState<RecordFixScreen> createState() => _RecordFixScreenState();
}

class _RecordFixScreenState extends ConsumerState<RecordFixScreen> with TickerProviderStateMixin {
  late AudioPlayer audioPlayer;
  bool isPlaying = false;
  Duration currentPosition = Duration.zero;
  Duration audioDuration = const Duration(seconds: 70); // 1:10 in seconds
  Timer? positionTimer;
  
  // API 데이터 관련
  bool isLoading = true;
  String? errorMessage;
  Map<String, dynamic>? audioDetails;
  String? _tempAudioPath;
  Map<String, dynamic>? sentenceFeedback;
  List<CorrectionFeedback> feedbackList = [];
  
  // 현재 포커스된 피드백 인덱스
  int currentFeedbackIndex = 0;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late ScrollController _scrollController;
  Timer? _scrollTimer;
  

  // 각 피드백 아이템의 GlobalKey
  List<GlobalKey> _feedbackKeys = [];

  @override
  void initState() {
    super.initState();
    audioPlayer = AudioPlayer();
    _initializeAudio();
    
    // ScrollController 초기화
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    
    // 애니메이션 컨트롤러 초기화
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    
    _animationController.forward();
    
    // API 데이터 로드
    if (widget.audioId != null) {
      _loadAudioDetails();
    } else {
      // audioId가 없으면 더미 데이터 사용
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    positionTimer?.cancel();
    _scrollTimer?.cancel();
    audioPlayer.dispose();
    _animationController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _cleanupTempFile();
    super.dispose();
  }

  Future<void> _loadAudioDetails() async {
    if (widget.audioId == null) return;
    
    try {
      print('[DEBUG] 음성 상세 정보 로드 시작, audioId: ${widget.audioId}');
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      final details = await AuthService.getAudioDetails(widget.audioId!);
      print('[DEBUG] 음성 상세 정보 로드 완료: ${details.keys}');

      // 음성 데이터를 임시 파일로 저장
      if (details['audioData'] != null) {
        await _saveAudioToTempFile(details['audioData']);
      }

      setState(() {
        audioDetails = details;
      });
      
      // 문장 분석 피드백 로드
      await _loadSentenceFeedback();
    } catch (e) {
      print('[DEBUG] 음성 상세 정보 로드 실패: $e');
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  Future<void> _loadSentenceFeedback() async {
    if (widget.audioId == null) return;
    
    try {
      print('[DEBUG] 문장 분석 피드백 로드 시작, audioId: ${widget.audioId}');
      
      // Riverpod Provider를 사용하여 데이터 로드
      final audioData = await ref.read(audioDataProvider.notifier).loadAudioData(widget.audioId!);
      print('[DEBUG] Riverpod - 문장 분석 피드백 로드 완료');
      
      setState(() {
        sentenceFeedback = audioData.feedback;
        
        // Provider에서 가져온 CorrectionFeedback 리스트 사용
        feedbackList = audioData.correctionFeedbacks;
        
        // GlobalKey 생성
        _feedbackKeys = List.generate(feedbackList.length, (index) => GlobalKey());
        
        isLoading = false;
      });
    } catch (e) {
      print('[DEBUG] 문장 분석 피드백 로드 실패: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _saveAudioToTempFile(List<int> audioData) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/audio_${widget.audioId}.m4a');
      await tempFile.writeAsBytes(audioData);
      _tempAudioPath = tempFile.path;
      print('[DEBUG] 임시 오디오 파일 저장 완료: $_tempAudioPath');
      
      // 오디오 파일의 실제 길이를 가져오기
      await audioPlayer.setSourceDeviceFile(_tempAudioPath!);
    } catch (e) {
      print('[DEBUG] 임시 오디오 파일 저장 실패: $e');
    }
  }

  void _cleanupTempFile() {
    if (_tempAudioPath != null) {
      try {
        File(_tempAudioPath!).deleteSync();
        print('[DEBUG] 임시 파일 삭제 완료');
      } catch (e) {
        print('[DEBUG] 임시 파일 삭제 실패: $e');
      }
    }
  }

  void _initializeAudio() {
    // 실제 음성 파일이 있다면 여기서 로드
    // audioPlayer.setSourceAsset('assets/sample_audio.mp3');

    audioPlayer.onDurationChanged.listen((Duration duration) {
      setState(() {
        audioDuration = duration;
      });
    });

    audioPlayer.onPositionChanged.listen((Duration position) {
      setState(() {
        currentPosition = position;
      });
    });

    audioPlayer.onPlayerStateChanged.listen((PlayerState state) {
      setState(() {
        isPlaying = state == PlayerState.playing;
      });
    });
  }

  Future<void> _togglePlayPause() async {
    if (_tempAudioPath != null) {
      // 실제 오디오 파일이 있는 경우
      if (isPlaying) {
        await audioPlayer.pause();
      } else {
        if (currentPosition == Duration.zero) {
          await audioPlayer.play(DeviceFileSource(_tempAudioPath!));
        } else {
          await audioPlayer.resume();
        }
      }
    } else {
      // 오디오 파일이 없으므로 시뮬레이션으로 구현
      if (isPlaying) {
        positionTimer?.cancel();
        setState(() {
          isPlaying = false;
        });
      } else {
        _simulateAudioPlayback();
      }
    }
  }

  void _simulateAudioPlayback() {
    setState(() {
      isPlaying = true;
    });

    positionTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (currentPosition < audioDuration) {
        setState(() {
          currentPosition += const Duration(milliseconds: 100);
        });
      } else {
        timer.cancel();
        setState(() {
          isPlaying = false;
          currentPosition = Duration.zero;
        });
      }
    });
  }

  void _seekToPosition(double position) {
    final newPosition = Duration(
      milliseconds: (audioDuration.inMilliseconds * position).round(),
    );

    setState(() {
      currentPosition = newPosition;
    });

    // 실제 오디오 플레이어가 있다면 여기서 seek
    // audioPlayer.seek(newPosition);
  }

  // 스크롤 리스너 - 현재 보이는 피드백 아이템을 감지
  void _onScroll() {
    if (!_scrollController.hasClients) return;
    
    // 기존 타이머 취소
    _scrollTimer?.cancel();
    
    // 즉시 한 번 실행하고
    _updateFocusIndex();
    
    // 추가로 50ms 후에도 실행 (안정성)
    _scrollTimer = Timer(const Duration(milliseconds: 50), () {
      _updateFocusIndex();
    });
  }

  void _updateFocusIndex() {
    if (!_scrollController.hasClients) return;
    
    final viewportHeight = _scrollController.position.viewportDimension;
    final viewportCenter = viewportHeight / 2; // 화면의 중앙 (고정값)
    
    int bestIndex = -1;  // 초기값을 -1로 설정
    double minDistance = double.infinity;
    
    // 모든 교정문 확인 (역방향 스크롤도 지원)
    for (int i = 0; i < _feedbackKeys.length; i++) {
      final key = _feedbackKeys[i];
      final context = key.currentContext;
      
      if (context != null) {
        final renderBox = context.findRenderObject() as RenderBox?;
        
        if (renderBox != null && renderBox.hasSize) {
          try {
            // 화면상의 위치 (스크롤과 무관한 화면 좌표)
            final position = renderBox.localToGlobal(Offset.zero);
            final itemTop = position.dy;
            final itemHeight = renderBox.size.height;
            final itemBottom = itemTop + itemHeight;
            final itemCenter = itemTop + (itemHeight / 2);
            
            // 화면에 보이는지 확인 (더 넓은 범위)
            if (itemBottom > -100 && itemTop < viewportHeight + 100) {
              // 화면 중앙과의 거리
              final distance = (itemCenter - viewportCenter).abs();
              
              // 가장 가까운 아이템 추적
              if (distance < minDistance) {
                minDistance = distance;
                bestIndex = i;
              }
            }
          } catch (e) {
            // 좌표 계산 중 오류 발생 시 무시
            continue;
          }
        }
      }
    }
    
    // 유효한 아이템을 찾았고, 현재와 다르면 변경
    // 거리 조건도 추가 (너무 멀리 있지 않은 경우만)
    if (bestIndex >= 0 && bestIndex != currentFeedbackIndex && minDistance < viewportHeight) {
      _changeFocusTo(bestIndex, 'scroll');
    }
  }

  // 통합된 포커스 변경 함수
  void _changeFocusTo(int newIndex, String source) {
    if (newIndex >= 0 && newIndex < feedbackList.length && newIndex != currentFeedbackIndex) {
      setState(() {
        currentFeedbackIndex = newIndex;
      });
    }
  }

  // 이전/다음 화면 이동 함수들
  void _goToPreviousScreen() {
    if (feedbackList.isEmpty) {
      // 피드백이 없으면 이전 화면으로
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/record-test?audioId=${widget.audioId}');
      }
    } else if (currentFeedbackIndex > 0) {
      setState(() {
        currentFeedbackIndex--;
      });
      _scrollToFeedback(currentFeedbackIndex);
    } else {
      // 첫 번째 피드백에서 이전 누르면 이전 화면으로
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/record-test?audioId=${widget.audioId}');
      }
    }
  }

  void _goToNextScreen() {
    if (feedbackList.isEmpty) {
      // 피드백이 없으면 최종 피드백 화면으로
      if (widget.audioId != null) {
        context.push('/record-final?audioId=${widget.audioId}');
      } else {
        context.push('/record-final');
      }
    } else if (currentFeedbackIndex < feedbackList.length - 1) {
      setState(() {
        currentFeedbackIndex++;
      });
      _scrollToFeedback(currentFeedbackIndex);
    } else {
      // 마지막 피드백에서 다음 누르면 최종 피드백 화면으로
      if (widget.audioId != null) {
        context.push('/record-final?audioId=${widget.audioId}');
      } else {
        context.push('/record-final');
      }
    }
  }

  // 특정 피드백으로 스크롤
  void _scrollToFeedback(int index) {
    final key = _feedbackKeys[index];
    final context = key.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        alignment: 0.3, // 화면의 30% 위치에 배치
      );
    }
  }

  Widget _buildHighlightedText() {
    final audioText = sentenceFeedback?['audioText'] ?? 
                      audioDetails?['content']?['audioText'] ?? 
                      '음성 텍스트 변환 결과가 없습니다.';
    
    // 피드백이 없거나 현재 선택된 피드백에 example_original이 없으면 일반 텍스트 반환
    if (feedbackList.isEmpty || 
        currentFeedbackIndex >= feedbackList.length ||
        feedbackList[currentFeedbackIndex].exampleOriginal == null) {
      return Text(
        audioText,
        style: TextStyle(
          fontSize: 16,
          color: Colors.grey[800],
          height: 1.6,
        ),
      );
    }
    
    final highlightText = feedbackList[currentFeedbackIndex].exampleOriginal!;
    final index = audioText.indexOf(highlightText);
    
    // 하이라이트할 텍스트가 없으면 일반 텍스트 반환
    if (index == -1) {
      return Text(
        audioText,
        style: TextStyle(
          fontSize: 16,
          color: Colors.grey[800],
          height: 1.6,
        ),
      );
    }
    
    // 텍스트를 세 부분으로 나누기
    final beforeText = audioText.substring(0, index);
    final afterText = audioText.substring(index + highlightText.length);
    
    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontSize: 16,
          color: Colors.grey[800],
          height: 1.6,
        ),
        children: [
          TextSpan(text: beforeText),
          TextSpan(
            text: highlightText,
            style: TextStyle(
              backgroundColor: AppColors.primary.withValues(alpha: 0.2),
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
              decorationColor: AppColors.primary,
            ),
          ),
          TextSpan(text: afterText),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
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
          '일기 교정',
          style: TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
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
                          '데이터를 불러올 수 없습니다',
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
                          onPressed: _loadAudioDetails,
                          child: const Text('다시 시도'),
                        ),
                      ],
                    ),
                  )
                : Column(
          children: [
            // 스크롤 가능한 내용 영역
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 400), // 하단에 충분한 패딩 추가
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 일기 제목 섹션
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 20,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '일기 제목',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: Colors.grey[300]!),
                                ),
                                child: const Icon(
                                  Icons.edit,
                                  size: 16,
                                  color: Colors.black,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                audioDetails?['title']?.toString() ?? '일기 제목',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.2),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                IconButton(
                                  icon: Icon(
                                    isPlaying ? Icons.pause : Icons.play_arrow,
                                    size: 32,
                                    color: AppColors.primary,
                                  ),
                                  onPressed: _togglePlayPause,
                                ),
                                Expanded(
                                  child: GestureDetector(
                                    onTapDown: (details) {
                                      final RenderBox renderBox =
                                          context.findRenderObject()
                                              as RenderBox;
                                      final localPosition = renderBox
                                          .globalToLocal(
                                            details.globalPosition,
                                          );
                                      final waveformWidth =
                                          renderBox.size.width -
                                          80; // 버튼과 시간 표시 공간 제외
                                      final tapPosition =
                                          (localPosition.dx - 48) /
                                          waveformWidth; // 아이콘 버튼 크기 고려

                                      if (tapPosition >= 0 &&
                                          tapPosition <= 1) {
                                        _seekToPosition(tapPosition);
                                      }
                                    },
                                    child: SizedBox(
                                      height: 24,
                                      child: CustomPaint(
                                        painter: WaveformPainter(
                                          progress:
                                              currentPosition.inMilliseconds /
                                              audioDuration.inMilliseconds,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _formatDuration(currentPosition),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    Text(
                                      _formatDuration(audioDuration),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w400,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // 오디오 플레이어
                    const SizedBox(height: 32),
                    // 녹음 내용 섹션
                    Container(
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
                            '녹음 내용',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[800],
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildHighlightedText(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    // 여러 개의 피드백 섹션들 - 세로로 나열
                    if (feedbackList.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(24),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.green.withValues(alpha: 0.3), width: 1),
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
                              '언어 습관에 대한 피드백이 없습니다.\n계속해서 좋은 글쓰기 습관을 유지해주세요!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                color: Colors.grey[700],
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Column(
                        children: feedbackList.asMap().entries.map((entry) {
                        final index = entry.key;
                        final feedback = entry.value;
                        final isActive = index == currentFeedbackIndex;
                        
                        return GestureDetector(
                          onTap: () {
                            _changeFocusTo(index, 'tap');
                            _scrollToFeedback(index);
                          },
                          child: AnimatedContainer(
                            key: _feedbackKeys[index],
                            duration: const Duration(milliseconds: 300),
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              // 포커스된 피드백은 진한 파란색, 나머지는 연한 파란색
                              color: isActive 
                                  ? AppColors.primary 
                                  : AppColors.primary.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                              border: isActive 
                                  ? Border.all(color: AppColors.primary, width: 2)
                                  : Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 1),
                              boxShadow: isActive ? [
                                BoxShadow(
                                  color: AppColors.primary.withValues(alpha: 0.3),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ] : null,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: isActive ? 0.2 : 0.6),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    feedback.category,
                                    style: TextStyle(
                                      color: isActive ? Colors.white : AppColors.primary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  feedback.comment,
                                  style: TextStyle(
                                    color: isActive ? Colors.white : AppColors.primary,
                                    fontSize: 15,
                                    height: 1.6,
                                    fontWeight: isActive ? FontWeight.w400 : FontWeight.w500,
                                  ),
                                ),
                                if (feedback.exampleOriginal != null && feedback.exampleSuggestion != null) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: isActive 
                                          ? Colors.white.withValues(alpha: 0.15)
                                          : Colors.white.withValues(alpha: 0.5),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Icon(
                                              Icons.close,
                                              size: 16,
                                              color: isActive ? Colors.white70 : Colors.red[400],
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                feedback.exampleOriginal!,
                                                style: TextStyle(
                                                  color: isActive ? Colors.white70 : Colors.grey[700],
                                                  fontSize: 14,
                                                  decoration: TextDecoration.lineThrough,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Icon(
                                              Icons.check,
                                              size: 16,
                                              color: isActive ? Colors.white : Colors.green[600],
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                feedback.exampleSuggestion!,
                                                style: TextStyle(
                                                  color: isActive ? Colors.white : AppColors.primary,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    if (feedbackList.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      // 페이지 인디케이터
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          feedbackList.length,
                          (index) => Container(
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: index == currentFeedbackIndex
                                  ? AppColors.primary
                                  : AppColors.primary.withValues(alpha: 0.3),
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    // 세 개의 점 표시
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        3,
                        (index) => Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.grey[400],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    // 하단 텍스트 버튼
                    Center(
                      child: TextButton(
                        onPressed: () {},
                        child: Text(
                          '부분이 잘못됐어요 잘못된 내용이면서 말하는',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[500],
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32), // 버튼과의 간격
                  ],
                ),
              ),
            ),
            // 고정된 하단 버튼들만
            Container(
              color: AppColors.neutral,
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
              child: Row(
                children: [
                  // 이전 버튼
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
                        onPressed: _goToPreviousScreen,
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.chevron_left,
                              size: 20,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '이전',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // 다음 버튼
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
                        onPressed: _goToNextScreen,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                          elevation: 0,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              (feedbackList.isEmpty || currentFeedbackIndex < feedbackList.length - 1) ? '다음' : '완료',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              (feedbackList.isEmpty || currentFeedbackIndex < feedbackList.length - 1) ? Icons.arrow_forward : Icons.check, 
                              size: 20
                            ),
                          ],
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

// 웨이브폼 페인터
class WaveformPainter extends CustomPainter {
  final double progress;

  WaveformPainter({this.progress = 0.0});

  @override
  void paint(Canvas canvas, Size size) {
    final inactivePaint = Paint()
      ..color = Colors.grey[300]!
      ..strokeWidth = 2;

    final activePaint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 2;

    final waveCount = 40;
    final spacing = size.width / waveCount;
    final progressX = size.width * progress;

    for (int i = 0; i < waveCount; i++) {
      final x = i * spacing + spacing / 2;
      final height = (i % 3 == 0)
          ? size.height * 0.8
          : (i % 2 == 0)
          ? size.height * 0.5
          : size.height * 0.3;
      final y1 = (size.height - height) / 2;
      final y2 = y1 + height;

      // 재생 진행률에 따라 색상 결정
      final paint = x <= progressX ? activePaint : inactivePaint;

      canvas.drawLine(Offset(x, y1), Offset(x, y2), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return oldDelegate is WaveformPainter && oldDelegate.progress != progress;
  }
}
