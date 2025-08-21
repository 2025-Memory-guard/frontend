import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mental_care/constants/app_colors.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:mental_care/services/auth_service.dart';
import 'dart:async';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:audio_metadata_reader/audio_metadata_reader.dart';

class RecordTestView extends StatefulWidget {
  final int? audioId;

  const RecordTestView({super.key, this.audioId});

  @override
  State<RecordTestView> createState() => _RecordTestViewState();
}

class _RecordTestViewState extends State<RecordTestView>
    with TickerProviderStateMixin {
  late AudioPlayer audioPlayer;
  bool isPlaying = false;
  Duration currentPosition = Duration.zero;
  Duration audioDuration = const Duration(seconds: 0); // 초기값, 실제 오디오 파일 로드 시 업데이트됨
  Timer? positionTimer;

  // API 데이터 관련
  bool isLoading = true;
  String? errorMessage;
  Map<String, dynamic>? audioDetails;
  String? _tempAudioPath;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    audioPlayer = AudioPlayer();
    _initializeAudio();
    _setupAudioSession();
    _setGlobalAudioSettings();

    // 애니메이션 컨트롤러 초기화
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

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
    audioPlayer.dispose();
    _animationController.dispose();
    _cleanupTempFile();
    super.dispose();
  }

  Future<void> _loadAudioDetails() async {
    if (widget.audioId == null) return;

    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      // API 호출 시작
      final details = await AuthService.getAudioDetails(widget.audioId!);
      print('[DEBUG] API 응답 수신 완료 - 키들: ${details.keys.toList()}');

      // 기본 정보부터 먼저 표시
      if (mounted) {
        setState(() {
          audioDetails = details;
          isLoading = false;
        });
      }

      // API 응답에는 재생시간 정보가 없으므로 오디오 파일에서 직접 추출

      // 음성 데이터가 있으면 백그라운드에서 처리
      if (details['audioData'] != null) {
        try {
          // audioData 타입 안전성 확인
          final audioData = details['audioData'];
          print('[DEBUG] ============ API 오디오 데이터 수신 ============');
          print('[DEBUG] audioData 타입: ${audioData.runtimeType}');
          print('[DEBUG] audioData 크기: ${audioData is List ? audioData.length : "List가 아님"} bytes');
          
          if (audioData is List<int>) {
            print('[DEBUG] audioData는 List<int> 타입');
            print('[DEBUG] 첫 10바이트: ${audioData.take(10).toList()}');
            await _saveAudioToTempFile(audioData);
            print('[DEBUG] 실제 API 오디오 데이터 저장 완료');
          } else if (audioData is List) {
            print('[DEBUG] audioData는 List 타입 (List<dynamic>)');
            // List<dynamic>을 List<int>로 변환
            final convertedData = audioData.cast<int>();
            print('[DEBUG] 변환된 데이터 크기: ${convertedData.length} bytes');
            print('[DEBUG] 첫 10바이트: ${convertedData.take(10).toList()}');
            await _saveAudioToTempFile(convertedData);
            print('[DEBUG] 실제 API 오디오 데이터 변환 후 저장 완료');
          } else {
            print('[DEBUG] 오디오 데이터 타입이 올바르지 않음: ${audioData.runtimeType}');
          }
          print('[DEBUG] ===============================================');
        } catch (e) {
          print('[DEBUG] 실제 API 오디오 파일 저장 실패: $e');
          print('[DEBUG] 에러 상세: ${e.toString()}');
          // 오디오 파일 저장 실패해도 다른 기능은 사용할 수 있도록 함
        }
      } else {
        print('[DEBUG] API 응답에 audioData가 없음');
        print('[DEBUG] API 응답 전체 키: ${details.keys.toList()}');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          errorMessage = e.toString();
          isLoading = false;
        });
      }
    }
  }

  Future<void> _saveAudioToTempFile(List<int> audioData) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/audio_${widget.audioId}.m4a');
      
      print('[DEBUG] ========== 오디오 파일 저장 시작 ==========');
      print('[DEBUG] 임시 파일 경로: ${tempFile.path}');
      print('[DEBUG] 받은 오디오 데이터 크기: ${audioData.length} bytes');
      
      // 파일 형식 확인 (첫 바이트로 파일 타입 추정)
      if (audioData.length > 10) {
        final header = audioData.take(20).toList();
        print('[DEBUG] 파일 헤더 (첫 20바이트): $header');
        
        // M4A 파일인지 확인 (M4A는 보통 'ftyp' 시그니처로 시작)
        if (audioData.length > 4) {
          final signature = String.fromCharCodes(audioData.skip(4).take(4));
          print('[DEBUG] 파일 시그니처: $signature');
        }
      }
      
      // 오디오 데이터를 파일로 저장
      await tempFile.writeAsBytes(audioData);
      _tempAudioPath = tempFile.path;
      print('[DEBUG] 파일 저장 완료: $_tempAudioPath');

      // 파일이 실제로 생성되었는지 확인
      final fileExists = await tempFile.exists();
      if (fileExists) {
        final fileSize = await tempFile.length();
        print('[DEBUG] 저장된 파일 크기 확인: $fileSize bytes');
        print('[DEBUG] 원본 데이터와 크기 일치: ${fileSize == audioData.length}');
        
        // 1차: 오디오 메타데이터에서 재생시간 직접 추출 시도
        await _extractDurationFromAudioFile(_tempAudioPath!);
        
        // 2차: 오디오 플레이어에 파일 설정
        await audioPlayer.setSourceDeviceFile(_tempAudioPath!);
        print('[DEBUG] 오디오 플레이어 설정 완료');
        
        // 3차: 메타데이터에서 재생시간을 못 가져왔으면 AudioPlayer로 fallback
        if (audioDuration == Duration.zero) {
          print('[DEBUG] 메타데이터에서 재생시간을 못 가져왔으므로 AudioPlayer에서 재시도');
          await Future.delayed(const Duration(milliseconds: 300));
          
          for (int i = 0; i < 3; i++) {
            final duration = await audioPlayer.getDuration();
            if (duration != null && mounted) {
              setState(() {
                audioDuration = duration;
              });
              print('[DEBUG] AudioPlayer에서 재생시간 가져오기 성공: ${duration.inSeconds}초');
              break;
            }
            await Future.delayed(const Duration(milliseconds: 200));
          }
        } else {
          print('[DEBUG] 메타데이터에서 재생시간을 가져왔으므로 AudioPlayer 단계 건너뜀: ${audioDuration.inSeconds}초');
        }
      } else {
        throw Exception('오디오 파일 생성 실패');
      }
    } catch (e) {
      print('[DEBUG] 오디오 파일 저장 실패: $e');
      // 에러 발생 시 _tempAudioPath를 null로 설정
      _tempAudioPath = null;
      rethrow;
    }
  }

  Future<void> _extractDurationFromAudioFile(String filePath) async {
    try {
      print('[DEBUG] 오디오 메타데이터에서 재생시간 추출 시도: $filePath');
      
      // 오디오 메타데이터 읽기
      final metadata = await readMetadata(File(filePath));
      
      // metadata.duration이 실제로 Duration 타입인 것으로 보임
      // dynamic 타입으로 먼저 받아서 처리
      final dynamicDuration = metadata.duration;
      
      if (dynamicDuration != null) {
        Duration extractedDuration;
        
        // Duration 타입인지 int 타입인지 확인
        if (dynamicDuration is Duration) {
          extractedDuration = dynamicDuration;
          print('[DEBUG] duration은 Duration 타입');
        } else if (dynamicDuration is int) {
          final intDuration = dynamicDuration as int;
          extractedDuration = Duration(milliseconds: intDuration);
          print('[DEBUG] duration은 int 타입: ${intDuration}ms');
        } else {
          print('[DEBUG] duration 타입이 예상과 다름: ${dynamicDuration.runtimeType}');
          // 다른 타입인 경우 스킵
          return;
        }
        
        if (mounted) {
          setState(() {
            audioDuration = extractedDuration;
          });
        }
        
        print('[DEBUG] 메타데이터에서 재생시간 추출 성공: ${extractedDuration.inSeconds}초 (${extractedDuration.inMilliseconds}ms)');
        print('[DEBUG] 메타데이터 정보:');
        print('  - 제목: ${metadata.title}');
        print('  - 아티스트: ${metadata.artist}');
        print('  - 앨범: ${metadata.album}');
        print('  - 트랙번호: ${metadata.trackNumber}');
        
      } else {
        print('[DEBUG] 메타데이터에서 재생시간 정보 없음');
        print('[DEBUG] 메타데이터 제목: ${metadata.title}');
        print('[DEBUG] 메타데이터 아티스트: ${metadata.artist}');
      }
    } catch (e) {
      print('[DEBUG] 오디오 메타데이터 읽기 실패: $e');
      // 메타데이터 읽기 실패해도 AudioPlayer로 fallback 가능하므로 에러를 throw하지 않음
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


  Future<void> _setGlobalAudioSettings() async {
    try {
      // 기본 오디오 상태 로깅
      print('[DEBUG] 시스템 오디오 상태 확인 시작');
      print('[DEBUG] AudioPlayer 버전: ${AudioPlayer.global}');
    } catch (e) {
      print('[DEBUG] 오디오 상태 확인 실패: $e');
    }
  }

  Future<void> _setupAudioSession() async {
    try {
      // 기본 오디오 설정 (더 간단하게)
      await audioPlayer.setAudioContext(
        AudioContext(
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playAndRecord,
            options: {
              AVAudioSessionOptions.defaultToSpeaker,
              AVAudioSessionOptions.allowBluetooth,
            },
          ),
          android: AudioContextAndroid(
            isSpeakerphoneOn: true,
            stayAwake: true,
            contentType: AndroidContentType.speech,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.gain,
          ),
        ),
      );
      
      // 볼륨 설정
      await audioPlayer.setVolume(1.0);
      print('[DEBUG] 오디오 세션 설정 완료 (볼륨: 100%)');
    } catch (e) {
      print('[DEBUG] 오디오 세션 설정 실패: $e');
      // 설정 실패해도 기본 재생 시도
      try {
        await audioPlayer.setVolume(1.0);
        print('[DEBUG] 기본 볼륨 설정 완료');
      } catch (volumeError) {
        print('[DEBUG] 볼륨 설정도 실패: $volumeError');
      }
    }
  }

  void _initializeAudio() {
    audioPlayer.onDurationChanged.listen((Duration duration) {
      if (mounted) {
        setState(() {
          audioDuration = duration;
        });
        print('[DEBUG] onDurationChanged: ${duration.inSeconds}초');
      }
    });

    audioPlayer.onPositionChanged.listen((Duration position) {
      if (mounted) {
        setState(() {
          currentPosition = position;
        });
      }
    });

    audioPlayer.onPlayerStateChanged.listen((PlayerState state) {
      if (mounted) {
        setState(() {
          isPlaying = state == PlayerState.playing;
        });
        print('[DEBUG] 플레이어 상태 변경: $state');
      }
    });
  }

  Future<void> _togglePlayPause() async {
    print('[DEBUG] _togglePlayPause 호출, _tempAudioPath: $_tempAudioPath, isPlaying: $isPlaying');
    
    if (_tempAudioPath != null) {
      // 파일 존재 여부 재확인
      final file = File(_tempAudioPath!);
      final fileExists = await file.exists();
      print('[DEBUG] 오디오 파일 존재 여부: $fileExists, 경로: $_tempAudioPath');
      
      if (!fileExists) {
        print('[DEBUG] 오디오 파일이 존재하지 않음, 시뮬레이션으로 전환');
        _tempAudioPath = null;
        _togglePlayPause(); // 재귀 호출로 시뮬레이션 로직 실행
        return;
      }
      
      // 실제 오디오 파일이 있는 경우
      try {
        if (isPlaying) {
          print('[DEBUG] 오디오 일시정지');
          await audioPlayer.pause();
        } else {
          if (currentPosition == Duration.zero) {
            print('[DEBUG] 오디오 재생 시작: $_tempAudioPath');
            // 볼륨 다시 확인
            await audioPlayer.setVolume(1.0);
            
            // 파일 재생 시작
            await audioPlayer.play(DeviceFileSource(_tempAudioPath!));
            
            // 재생 상태 확인
            await Future.delayed(const Duration(milliseconds: 500));
            final state = audioPlayer.state;
            print('[DEBUG] 재생 시작 후 플레이어 상태: $state');
          } else {
            print('[DEBUG] 오디오 재생 재개');
            await audioPlayer.resume();
          }
        }
      } catch (e) {
        print('[DEBUG] 오디오 재생 중 오류: $e');
        // 재생 실패 시 시뮬레이션으로 전환
        _tempAudioPath = null;
        _togglePlayPause();
      }
    } else {
      // 오디오 파일이 없으므로 시뮬레이션으로 구현
      // 기본 재생시간이 0이면 30초로 설정 (예상 평균 녹음 시간)
      if (audioDuration == Duration.zero) {
        setState(() {
          audioDuration = const Duration(seconds: 30);
        });
      }
      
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
      if (!mounted) {
        timer.cancel();
        return;
      }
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

    // 실제 오디오 파일이 있다면 seek 수행
    if (_tempAudioPath != null) {
      try {
        audioPlayer.seek(newPosition);
        print('[DEBUG] 실제 오디오 파일 seek 수행: ${newPosition.inSeconds}초');
      } catch (e) {
        print('[DEBUG] Seek 실패: $e');
      }
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  void _goToNextScreen() {
    if (widget.audioId != null) {
      context.go('/record-fix?audioId=${widget.audioId}');
    } else {
      context.go('/record-fix');
    }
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
          '음성 테스트',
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
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: AppColors.primary),
                    const SizedBox(height: 16),
                    Text(
                      '음성 데이터를 불러오는 중...',
                      style: TextStyle(fontSize: 16, color: Colors.grey[600]),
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
                      '데이터를 불러올 수 없습니다',
                      style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      errorMessage!,
                      style: TextStyle(fontSize: 14, color: Colors.grey[500]),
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
                  // 스크롤 가능한 메인 콘텐츠 영역
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 40, 24, 100),
                      child: Column(
                        children: [
                          // 제목 섹션
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 24,
                            ),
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
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withValues(
                                          alpha: 0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        Icons.headphones,
                                        size: 24,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '음성 테스트',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            audioDetails?['title']
                                                    ?.toString() ??
                                                '음성 재생 및 확인',
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 32),

                          // 오디오 플레이어 섹션
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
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
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isPlaying 
                                  ? AppColors.primary.withValues(alpha: 0.1)
                                  : Colors.grey.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: isPlaying
                                    ? AppColors.primary.withValues(alpha: 0.2)
                                    : Colors.grey.withValues(alpha: 0.3),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  IconButton(
                                    icon: Icon(
                                      isPlaying
                                          ? Icons.pause
                                          : Icons.play_arrow,
                                      size: 32,
                                      color: isPlaying 
                                        ? AppColors.primary 
                                        : Colors.grey[600],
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
                                          color: isPlaying 
                                            ? AppColors.primary
                                            : Colors.grey[600],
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
                          ),

                          const SizedBox(height: 32),

                          // 텍스트 미리보기 섹션
                          Container(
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
                                    Icon(
                                      Icons.text_fields,
                                      size: 20,
                                      color: Colors.grey[600],
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '음성 내용 미리보기',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey[600],
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  audioDetails?['content']?['audioText']
                                          ?.toString() ??
                                      '음성 텍스트가 여기에 표시됩니다...',
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: Colors.grey[800],
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 40),

                          // 안내 텍스트
                          Text(
                            '음성이 제대로 녹음되었는지 확인해보세요',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                            textAlign: TextAlign.center,
                          ),

                          const SizedBox(height: 20),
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
                        // 괜찮아요 버튼 (홈으로 가기)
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
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.check_circle_outline,
                                    size: 20,
                                    color: Colors.grey[600],
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '괜찮아요',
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
                                  color: AppColors.primary.withValues(
                                    alpha: 0.3,
                                  ),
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
                                    '교정하기',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(Icons.arrow_forward, size: 20),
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

// 웨이브폼 페인터 (record_fix_screen과 동일)
class WaveformPainter extends CustomPainter {
  final double progress;

  WaveformPainter({this.progress = 0.0});

  @override
  void paint(Canvas canvas, Size size) {
    final inactivePaint = Paint()
      ..color = Colors.grey[300]!
      ..strokeWidth = 3;

    final activePaint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 3;

    final waveCount = 30;
    final spacing = size.width / waveCount;
    final progressX = size.width * progress;

    for (int i = 0; i < waveCount; i++) {
      final x = i * spacing + spacing / 2;
      final height = (i % 4 == 0)
          ? size.height * 0.9
          : (i % 3 == 0)
          ? size.height * 0.7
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
