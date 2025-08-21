import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mental_care/constants/app_colors.dart';
import 'package:mental_care/widgets/save_modal.dart';
import 'package:mental_care/widgets/complete_modal.dart';
import 'package:mental_care/services/audio_service.dart';
import 'package:mental_care/services/auth_service.dart';
import 'dart:async';

class RecordScreen extends StatefulWidget {
  const RecordScreen({super.key});

  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen> {
  final AudioService _audioService = AudioService();
  bool isPaused = false;
  bool isRecording = false;
  Duration recordDuration = Duration.zero;
  Timer? _timer;
  String? _recordingPath;
  bool _isUploading = false;
  double _currentVolume = 0.0;
  StreamSubscription<double>? _volumeSubscription;

  @override
  void initState() {
    super.initState();
    _startRecording();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _volumeSubscription?.cancel();
    if (isRecording) {
      _audioService.stopRecording();
    }
    super.dispose();
  }

  Future<void> _startRecording() async {
    final success = await _audioService.startRecording();
    if (success) {
      setState(() {
        isRecording = true;
      });
      _startTimer();
      _startVolumeListening();
    } else {
      // 권한이 거부된 경우 사용자에게 알림
      _showPermissionDialog();
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!isPaused) {
        setState(() {
          recordDuration = Duration(seconds: recordDuration.inSeconds + 1);
        });
      }
    });
  }

  Future<void> _pauseResume() async {
    if (isPaused) {
      await _audioService.resumeRecording();
    } else {
      await _audioService.pauseRecording();
    }

    setState(() {
      isPaused = !isPaused;
    });
  }

  Future<void> _restartRecording() async {
    // 현재 녹음 중지
    if (isRecording) {
      await _audioService.stopRecording();
    }

    // 타이머 리셋
    _timer?.cancel();
    setState(() {
      recordDuration = Duration.zero;
      isPaused = false;
      isRecording = false;
    });

    // 새로운 녹음 시작
    await _startRecording();
  }

  Future<void> _completeRecording() async {
    print('[DEBUG] _completeRecording 시작, isRecording: $isRecording');

    if (isRecording) {
      print('[DEBUG] 녹음 중단 요청');
      final path = await _audioService.stopRecording();
      print('[DEBUG] stopRecording 결과: $path');

      if (path != null) {
        _recordingPath = path;
        print('[DEBUG] 녹음 파일 경로 저장: $_recordingPath');
        setState(() {
          isRecording = false;
        });
        _timer?.cancel();
        print('[DEBUG] 타이머 취소 및 상태 업데이트 완료');
        _showSaveModal();
        print('[DEBUG] SaveModal 표시 완료');
      } else {
        print('[DEBUG] 녹음 파일 경로가 null');
      }
    } else {
      print('[DEBUG] 녹음이 진행 중이 아님');
    }
  }

  Future<void> _saveRecording() async {
    print('[DEBUG] _saveRecording 시작');

    if (_recordingPath == null) {
      print('[DEBUG] 녹음 파일 경로가 null입니다');
      return;
    }

    if (_isUploading) {
      print('[DEBUG] 이미 업로드 중입니다');
      return;
    }

    print('[DEBUG] 녹음 파일 경로: $_recordingPath');
    print('[DEBUG] 업로드 상태 변경: false -> true');

    setState(() {
      _isUploading = true;
    });

    try {
      print('[DEBUG] AuthService.saveAudioFile 호출 시작');
      final result = await AuthService.saveAudioFile(_recordingPath!);
      print('[DEBUG] API 호출 완료, 결과: $result');

      // 업로드 모달 닫기
      if (mounted) {
        print('[DEBUG] 업로드 모달 닫기');
        context.pop();
      }

      // 성공적으로 저장된 경우
      if (result['audioId'] != null) {
        print('[DEBUG] 저장 성공, audioId: ${result['audioId']}');
        print(
          '[DEBUG] consecutiveRecordingDays: ${result['consecutiveRecordingDays']}',
        );
        // 저장 완료 후 CompleteModal 표시
        _showCompleteModal(result);
      } else {
        print('[DEBUG] 결과에 audioId가 없습니다');
      }
    } catch (e) {
      print('[DEBUG] 저장 중 에러 발생: $e');
      print('[DEBUG] 에러 타입: ${e.runtimeType}');

      // 업로드 모달 닫기
      if (mounted) {
        print('[DEBUG] 에러 상황에서 업로드 모달 닫기');
        context.pop();
      }
      // 에러 발생 시 사용자에게 알림
      _showErrorDialog(e.toString());
    } finally {
      print('[DEBUG] 업로드 상태 변경: true -> false');
      setState(() {
        _isUploading = false;
      });
      print('[DEBUG] _saveRecording 완료');
    }
  }

  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('마이크 권한 필요'),
        content: const Text('음성 녹음을 위해 마이크 접근 권한이 필요합니다. 설정에서 권한을 허용해주세요.'),
        actions: [
          TextButton(
            onPressed: () {
              context.pop();
              context.pop();
            },
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String errorMessage) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('저장 실패'),
        content: Text('녹음 파일 저장에 실패했습니다.\n\n$errorMessage'),
        actions: [
          TextButton(
            onPressed: () {
              context.pop();
            },
            child: const Text('확인'),
          ),
          TextButton(
            onPressed: () {
              context.pop();
              // 이미 업로드 중이 아닐 때만 다시 시도
              if (!_isUploading) {
                _saveRecording(); // 다시 시도
              }
            },
            child: const Text('다시 시도'),
          ),
        ],
      ),
    );
  }

  void _showSaveModal() {
    print('[DEBUG] _showSaveModal 시작');
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: SaveModalWithAnimation(
          onSave: () async {
            print('[DEBUG] SaveModalWithAnimation onSave 콜백 호출됨');
            // 이미 업로드 중이면 중복 호출 방지
            if (_isUploading) {
              print('[DEBUG] 이미 업로드 중이므로 중복 호출 방지');
              return;
            }
            // SaveModalWithAnimation이 이미 모달을 닫으므로 여기서는 닫지 않음
            _showUploadingModal(); // 업로드 모달 표시
            print('[DEBUG] 업로드 모달 표시 완료');
            await _saveRecording();
            print('[DEBUG] _saveRecording 호출 완료');
          },
        ),
      ),
    );
    print('[DEBUG] _showSaveModal 완료');
  }

  void _showUploadingModal() {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: SaveModal(onSave: () {}),
      ),
    );
  }

  void _showCompleteModal([Map<String, dynamic>? result]) {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: CompleteModal(
          onClose: () {
            context.go('/main');
          },
          consecutiveRecordingDays: result?['consecutiveRecordingDays'],
          audioId: result?['audioId'],
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes);
    final seconds = twoDigits(duration.inSeconds % 60);
    return '$minutes : $seconds';
  }

  void _startVolumeListening() {
    final volumeStream = _audioService.volumeStream;
    if (volumeStream != null) {
      _volumeSubscription = volumeStream.listen((volume) {
        setState(() {
          _currentVolume = volume;
        });
      });
    }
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
          onPressed: () async {
            if (isRecording) {
              await _audioService.stopRecording();
            }
            context.pop();
          },
        ),
        title: Text(
          isPaused ? '7월 25일 (금)' : '오늘의 일기',
          style: const TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 40),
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
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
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
                          '${DateTime.now().month}월 ${DateTime.now().day}일 음성녹음',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      isPaused
                          ? '녹음이 일시정지되었어요'
                          : isRecording
                          ? '녹음이 진행 중이에요'
                          : '녹음을 시작합니다',
                      style: const TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                    const SizedBox(height: 40),
                    MicrophoneButton(
                      isPaused: isPaused,
                      isRecording: isRecording,
                      volume: _currentVolume,
                    ),
                    const SizedBox(height: 40),
                    RecordTimer(
                      isPaused: isPaused,
                      duration: recordDuration,
                      isRecording: isRecording,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 40),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Column(
                      children: [
                        IconButton(
                          onPressed: isRecording ? _restartRecording : null,
                          icon: Icon(
                            Icons.replay,
                            size: 32,
                            color: isRecording
                                ? Colors.grey[700]
                                : Colors.grey[400],
                          ),
                        ),
                        Text(
                          '다시하기',
                          style: TextStyle(
                            fontSize: 12,
                            color: isRecording
                                ? Colors.grey[700]
                                : Colors.grey[400],
                          ),
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        IconButton(
                          onPressed: isRecording ? _pauseResume : null,
                          icon: Icon(
                            isPaused ? Icons.play_arrow : Icons.pause,
                            size: 32,
                            color: isRecording
                                ? Colors.grey[700]
                                : Colors.grey[400],
                          ),
                        ),
                        Text(
                          isPaused ? '시작하기' : '멈추기',
                          style: TextStyle(
                            fontSize: 12,
                            color: isRecording
                                ? Colors.grey[700]
                                : Colors.grey[400],
                          ),
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        IconButton(
                          onPressed: isRecording ? _completeRecording : null,
                          icon: Icon(
                            Icons.check,
                            size: 32,
                            color: isRecording
                                ? AppColors.primary
                                : Colors.grey[400],
                          ),
                        ),
                        Text(
                          '완료하기',
                          style: TextStyle(
                            fontSize: 12,
                            color: isRecording
                                ? AppColors.primary
                                : Colors.grey[400],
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
      ),
    );
  }
}

class MicrophoneButton extends StatelessWidget {
  final bool isPaused;
  final bool isRecording;
  final double volume;

  const MicrophoneButton({
    super.key,
    this.isPaused = false,
    this.isRecording = false,
    this.volume = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    if (!isRecording || isPaused) {
      // 녹음 중이 아니거나 일시정지 상태 - 회색 원
      return Container(
        width: 180,
        height: 180,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.grey[300],
        ),
        child: Center(
          child: Image.asset(
            'lib/assets/micIcon.png',
            width: 60,
            height: 60,
            color: Colors.white,
          ),
        ),
      );
    }

    // 음성 레벨에 따라 그라데이션 강도 결정 (임계값 0.4 이상일 때만 나타남)
    final showGradient = volume > 0.4;
    final gradientIntensity = showGradient
        ? (volume * 1.5).clamp(0.3, 1.0)
        : 0.0;

    return Stack(
      alignment: Alignment.center,
      children: [
        // 가장 바깥쪽 원 - 음성 레벨에 따라 나타남/사라짐
        if (showGradient)
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 100 + (80 * gradientIntensity), // 100~180 사이에서 변함
            height: 100 + (80 * gradientIntensity),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(
                alpha: 0.1 * gradientIntensity,
              ),
            ),
          ),
        // 중간 원 - 음성 레벨에 따라 나타남/사라짐
        if (showGradient)
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 100 + (60 * gradientIntensity), // 100~160 사이에서 변함
            height: 100 + (60 * gradientIntensity),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(
                alpha: 0.2 * gradientIntensity,
              ),
            ),
          ),
        // 안쪽 원 - 음성 레벨에 따라 나타남/사라짐
        if (showGradient)
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 100 + (40 * gradientIntensity), // 100~140 사이에서 변함
            height: 100 + (40 * gradientIntensity),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(
                alpha: 0.3 * gradientIntensity,
              ),
            ),
          ),
        // 메인 마이크 버튼 - 항상 표시
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Image.asset(
              'lib/assets/micIcon.png',
              width: 40,
              height: 40,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

class RecordTimer extends StatelessWidget {
  final bool isPaused;
  final Duration duration;
  final bool isRecording;

  const RecordTimer({
    super.key,
    this.isPaused = false,
    required this.duration,
    this.isRecording = false,
  });

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes);
    final seconds = twoDigits(duration.inSeconds % 60);
    return '$minutes : $seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: (!isRecording || isPaused) ? Colors.grey : Colors.red,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          _formatDuration(duration),
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
