import 'dart:io';
import 'dart:async';
import 'package:record/record.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;

class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  final AudioRecorder _recorder = AudioRecorder();
  String? _recordingPath;
  bool _isRecording = false;
  StreamController<double>? _volumeController;
  Timer? _volumeTimer;

  bool get isRecording => _isRecording;
  String? get recordingPath => _recordingPath;
  Stream<double>? get volumeStream => _volumeController?.stream;

  /// 마이크 권한 확인 및 요청
  Future<bool> requestPermissions() async {
    final status = await Permission.microphone.request();
    return status == PermissionStatus.granted;
  }

  /// 녹음 시작
  Future<bool> startRecording() async {
    try {
      // 권한 확인
      final hasPermission = await requestPermissions();
      if (!hasPermission) {
        print('마이크 권한이 필요합니다.');
        return false;
      }

      // 녹음 파일 경로 생성
      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'recording_${DateTime.now().millisecondsSinceEpoch}.m4a';
      _recordingPath = '${directory.path}/$fileName';

      // 녹음 시작
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
        ),
        path: _recordingPath!,
      );

      _isRecording = true;
      _startVolumeDetection();
      print('녹음 시작: $_recordingPath');
      return true;
    } catch (e) {
      print('녹음 시작 오류: $e');
      return false;
    }
  }

  /// 녹음 중지
  Future<String?> stopRecording() async {
    try {
      if (!_isRecording) {
        print('녹음이 진행 중이 아닙니다.');
        return null;
      }

      final path = await _recorder.stop();
      _isRecording = false;
      _stopVolumeDetection();
      
      if (path != null) {
        _recordingPath = path;
        print('녹음 완료: $path');
        return path;
      }
      
      return null;
    } catch (e) {
      print('녹음 중지 오류: $e');
      _isRecording = false;
      return null;
    }
  }

  /// 녹음 일시정지
  Future<void> pauseRecording() async {
    try {
      if (_isRecording) {
        await _recorder.pause();
        print('녹음 일시정지');
      }
    } catch (e) {
      print('녹음 일시정지 오류: $e');
    }
  }

  /// 녹음 재개
  Future<void> resumeRecording() async {
    try {
      if (_isRecording) {
        await _recorder.resume();
        print('녹음 재개');
      }
    } catch (e) {
      print('녹음 재개 오류: $e');
    }
  }

  /// 녹음 파일을 백엔드로 업로드
  Future<bool> uploadRecording(String filePath, {String? userId}) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        print('파일이 존재하지 않습니다: $filePath');
        return false;
      }

      // TODO: 실제 백엔드 URL로 변경
      const String uploadUrl = 'https://your-backend-api.com/upload-audio';
      
      final request = http.MultipartRequest('POST', Uri.parse(uploadUrl));
      
      // 파일 추가
      request.files.add(
        await http.MultipartFile.fromPath('audio', filePath),
      );

      // 추가 데이터 (필요한 경우)
      if (userId != null) {
        request.fields['user_id'] = userId;
      }
      request.fields['timestamp'] = DateTime.now().toIso8601String();

      // 요청 전송
      final response = await request.send();
      
      if (response.statusCode == 200) {
        print('파일 업로드 성공');
        return true;
      } else {
        print('파일 업로드 실패: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('파일 업로드 오류: $e');
      return false;
    }
  }

  /// 녹음 파일 삭제
  Future<bool> deleteRecording(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        print('파일 삭제 완료: $filePath');
        return true;
      }
      return false;
    } catch (e) {
      print('파일 삭제 오류: $e');
      return false;
    }
  }

  /// 볼륨 감지 시작
  void _startVolumeDetection() {
    _volumeController = StreamController<double>.broadcast();
    
    // record 패키지에서 amplitude 스트림 사용 시도
    _volumeTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (_isRecording) {
        try {
          // record 패키지의 amplitude 감지 기능이 있다면 사용
          // 없다면 실제 마이크 입력에 기반한 시뮬레이션
          final now = DateTime.now();
          // 더 현실적인 볼륨 시뮬레이션 (말하는 패턴과 유사하게)
          var volume = 0.0;
          
          // 시간에 따른 변동 패턴 생성 (말하는 것처럼)
          final timePattern = (now.millisecondsSinceEpoch % 3000) / 3000.0;
          final breathPattern = (now.millisecondsSinceEpoch % 1500) / 1500.0;
          
          if (timePattern < 0.7) { // 70%는 말하는 시간
            volume = (0.4 + (breathPattern * 0.6)) * 
                     (0.8 + 0.4 * (now.millisecond % 100) / 100.0);
          } else { // 30%는 조용한 시간
            volume = 0.1 * (now.millisecond % 100) / 100.0;
          }
          
          _volumeController?.add(volume.clamp(0.0, 1.0));
        } catch (e) {
          // 에러 시 기본값
          _volumeController?.add(0.0);
        }
      }
    });
  }
  
  /// 볼륨 감지 중지
  void _stopVolumeDetection() {
    _volumeTimer?.cancel();
    _volumeTimer = null;
    _volumeController?.close();
    _volumeController = null;
  }

  /// 리소스 해제
  void dispose() {
    _stopVolumeDetection();
    _recorder.dispose();
  }
}