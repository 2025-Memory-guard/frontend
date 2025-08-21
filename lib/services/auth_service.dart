import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'token_manager.dart';
import '../models/home_data.dart';

class AuthService {
  static String get baseUrl => dotenv.env['BASE_SERVER_URL'] ?? '';
  static String get alarmUrl => dotenv.env['ALARM_SERVER_URL'] ?? '';

  // 피보호자 설정 페이지 데이터 가져오기
  static Future<List<Map<String, dynamic>>> getWardSettingData() async {
    try {
      final token = await TokenManager.getAccessToken();
      print('[DEBUG] 피보호자 설정 - 토큰: ${token?.substring(0, 20)}...');

      if (token == null) {
        throw Exception('로그인이 필요합니다.');
      }

      final url = '$baseUrl/api/user/setting';
      print('[DEBUG] 피보호자 설정 - 요청 URL: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('[DEBUG] 피보호자 설정 - 응답 상태코드: ${response.statusCode}');
      print('[DEBUG] 피보호자 설정 - 응답 헤더: ${response.headers}');
      print('[DEBUG] 피보호자 설정 - 응답 본문: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        print('[DEBUG] 피보호자 설정 - 파싱된 데이터: $responseData');

        // responseData가 List인지 확인
        if (responseData is List) {
          // 빈 배열이거나 List<Map<String, dynamic>>로 안전하게 변환
          return responseData.map<Map<String, dynamic>>((item) {
            if (item is Map<String, dynamic>) {
              return item;
            } else {
              // item이 Map이 아닌 경우 빈 Map 반환
              print('[DEBUG] 예상치 못한 아이템 타입: ${item.runtimeType}');
              return <String, dynamic>{};
            }
          }).toList();
        } else {
          print('[DEBUG] 응답이 List가 아님: ${responseData.runtimeType}');
          // List가 아닌 경우 빈 List 반환
          return <Map<String, dynamic>>[];
        }
      } else if (response.statusCode == 401) {
        throw Exception('인증이 만료되었습니다. 다시 로그인해주세요.');
      } else if (response.statusCode == 400) {
        throw Exception('잘못된 요청입니다. 응답: ${response.body}');
      } else {
        throw Exception(
          '설정 데이터 로드 실패: ${response.statusCode}, 응답: ${response.body}',
        );
      }
    } catch (e) {
      print('[DEBUG] 피보호자 설정 API 오류: $e');
      print('[DEBUG] 오류 타입: ${e.runtimeType}');
      rethrow;
    }
  }

  // 보호자 설정 페이지 데이터 가져오기
  static Future<Map<String, dynamic>> getSupporterSettingData() async {
    try {
      final token = await TokenManager.getAccessToken();
      print('[DEBUG] 보호자 설정 - 토큰: ${token?.substring(0, 20)}...');

      if (token == null) {
        throw Exception('로그인이 필요합니다.');
      }

      final url = '$baseUrl/api/guard/setting';
      print('[DEBUG] 보호자 설정 - 요청 URL: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('[DEBUG] 보호자 설정 - 응답 상태코드: ${response.statusCode}');
      print('[DEBUG] 보호자 설정 - 응답 헤더: ${response.headers}');
      print('[DEBUG] 보호자 설정 - 응답 본문: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        print('[DEBUG] 보호자 설정 - 파싱된 데이터: $responseData');

        // responseData가 Map인지 확인
        if (responseData is Map<String, dynamic>) {
          return responseData;
        } else if (responseData is List) {
          print('[DEBUG] 응답이 List 타입 - 내용: $responseData');
          if (responseData.isEmpty) {
            print('[DEBUG] 빈 배열 - 기본 구조로 반환');
            // 빈 배열인 경우 기본 구조 반환
            return <String, dynamic>{
              'userName': '',
              'primaryWardUserDto': null,
            };
          } else {
            // List에 데이터가 있는 경우, primary가 true인 피보호자를 찾아서 사용
            Map<String, dynamic>? primaryWard;

            for (var ward in responseData) {
              if (ward is Map<String, dynamic> && ward['primary'] == true) {
                primaryWard = ward;
                break;
              }
            }

            // primary가 없으면 첫 번째 항목을 사용 (fallback)
            primaryWard ??= responseData.first as Map<String, dynamic>;

            print('[DEBUG] Primary 피보호자 데이터: $primaryWard');
            return <String, dynamic>{
              'userName': '', // API에서 userName을 별도로 주지 않으므로 빈 문자열
              'primaryWardUserDto': primaryWard,
            };
          }
        } else {
          print('[DEBUG] 응답이 예상과 다른 타입: ${responseData.runtimeType}');
          print('[DEBUG] 응답 내용: $responseData');
          // 예상치 못한 응답의 경우 빈 Map 반환
          return <String, dynamic>{'userName': '', 'primaryWardUserDto': null};
        }
      } else if (response.statusCode == 401) {
        throw Exception('인증이 만료되었습니다. 다시 로그인해주세요.');
      } else if (response.statusCode == 400) {
        throw Exception('잘못된 요청입니다. 응답: ${response.body}');
      } else {
        throw Exception(
          '설정 데이터 로드 실패: ${response.statusCode}, 응답: ${response.body}',
        );
      }
    } catch (e) {
      print('[DEBUG] 보호자 설정 API 오류: $e');
      print('[DEBUG] 오류 타입: ${e.runtimeType}');
      rethrow;
    }
  }

  // 보호자 홈 화면 데이터 가져오기
  static Future<Map<String, dynamic>> getSupporterHomeData() async {
    try {
      final token = await TokenManager.getAccessToken();
      if (token == null) {
        throw Exception('로그인이 필요합니다.');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/api/guard/home'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('[DEBUG] 보호자 홈 API 응답: ${response.statusCode}');
      print('[DEBUG] 응답 내용: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return responseData;
      } else if (response.statusCode == 401) {
        throw Exception('인증이 만료되었습니다. 다시 로그인해주세요.');
      } else {
        throw Exception('보호자 홈 데이터 로드 실패: ${response.statusCode}');
      }
    } catch (e) {
      print('[DEBUG] 보호자 홈 API 오류: $e');
      rethrow;
    }
  }

  // 피보호자 회원가입
  Future<String> signupWard({
    required String userId,
    required String username,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/ward/signup'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'userId': userId,
          'username': username,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        return response.body;
      } else if (response.statusCode == 400) {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ?? '이미 존재하는 아이디 또는 사용자명입니다');
      } else {
        throw Exception('회원가입 실패: Status Code ${response.statusCode}');
      }
    } catch (e) {
      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection refused')) {
        throw Exception('서버에 연결할 수 없습니다. 서버가 실행 중인지 확인해주세요.');
      }
      rethrow;
    }
  }

  // 보호자 회원가입
  Future<String> signupGuard({
    required String userId,
    required String username,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/guard/signup'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'userId': userId,
          'username': username,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        return response.body;
      } else if (response.statusCode == 400) {
        final errorData = jsonDecode(response.body);
        String errorMessage = errorData['message'] ?? '회원가입 실패';
        if (errorMessage.contains('duplicate')) {
          errorMessage = '이미 존재하는 아이디 또는 사용자명입니다';
        }
        throw Exception(errorMessage);
      } else if (response.statusCode == 500) {
        throw Exception('서버 오류: 보호자 권한이 설정되지 않았습니다');
      } else {
        throw Exception('회원가입 실패: Status Code ${response.statusCode}');
      }
    } catch (e) {
      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection refused')) {
        throw Exception('서버에 연결할 수 없습니다. 서버가 실행 중인지 확인해주세요.');
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> login(
    String userId,
    String password, {
    bool autoLogin = false,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/user/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'userId': userId, 'password': password}),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        // API 스펙에 맞게 수정
        String? userType;
        if (responseData['roles'] != null &&
            responseData['roles'] is List &&
            (responseData['roles'] as List).isNotEmpty) {
          userType = responseData['roles'][0]; // ["ROLE_USER"] -> "ROLE_USER"
        }
        String? username =
            responseData['userId']; // username 필드가 없으므로 userId 사용

        final cookies = response.headers['set-cookie'];
        if (cookies != null) {
          final refreshToken = TokenManager.extractRefreshTokenFromCookie(
            cookies,
          );
          if (refreshToken != null && responseData['accessToken'] != null) {
            await TokenManager.saveTokens(
              accessToken: responseData['accessToken'],
              refreshToken: refreshToken,
              userType: userType ?? 'ROLE_USER', // 기본값 설정
              userId: userId,
              username: username ?? userId, // username이 없으면 userId 사용
            );
            await TokenManager.setAutoLogin(autoLogin);
          }
        }

        return responseData;
      } else if (response.statusCode == 401) {
        final errorData = jsonDecode(response.body);
        throw Exception(
          '인증 실패: ${errorData['message'] ?? 'userId가 존재하지 않거나 password가 틀렸습니다'}',
        );
      } else {
        throw Exception('로그인 실패: Status Code ${response.statusCode}');
      }
    } catch (e) {
      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection refused')) {
        throw Exception('서버에 연결할 수 없습니다. 서버가 실행 중인지 확인해주세요.');
      }
      rethrow;
    }
  }

  // Access Token 재발급
  static Future<Map<String, dynamic>> reissueToken() async {
    final refreshToken = await TokenManager.getRefreshToken();
    if (refreshToken == null) {
      throw Exception('Refresh Token이 없습니다. 다시 로그인해주세요.');
    }

    try {
      final cookieHeader = TokenManager.formatCookieForRequest(refreshToken);
      final response = await http.post(
        Uri.parse('$baseUrl/token/reissue'),
        headers: {'Cookie': cookieHeader},
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        // 새로운 refresh token이 있다면 업데이트
        final newCookies = response.headers['set-cookie'];
        if (newCookies != null) {
          final newRefreshToken = TokenManager.extractRefreshTokenFromCookie(
            newCookies,
          );
          if (newRefreshToken != null && responseData['accessToken'] != null) {
            final userInfo = await TokenManager.getUserInfo();
            await TokenManager.saveTokens(
              accessToken: responseData['accessToken'],
              refreshToken: newRefreshToken,
              userType: userInfo['userType'],
              userId: userInfo['userId'],
              username: userInfo['username'],
            );
          }
        } else if (responseData['accessToken'] != null) {
          // Access token만 업데이트
          await TokenManager.saveAccessToken(responseData['accessToken']);
        }

        return responseData;
      } else if (response.statusCode == 401) {
        // Refresh Token이 유효하지 않으면 토큰 삭제
        await TokenManager.clearTokens();
        throw Exception('Refresh Token이 유효하지 않습니다. 다시 로그인해주세요.');
      } else {
        throw Exception('토큰 재발급 실패: Status Code ${response.statusCode}');
      }
    } catch (e) {
      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection refused')) {
        throw Exception('서버에 연결할 수 없습니다. 서버가 실행 중인지 확인해주세요.');
      }
      rethrow;
    }
  }

  // 로그아웃 (토큰 삭제)
  // 보호자용 - 관리 페이지 데이터 (피보호자 목록 + 요청 관리)
  static Future<Map<String, dynamic>> getSupporterManagementData() async {
    try {
      final token = await TokenManager.getAccessToken();
      print('[DEBUG] 보호자 관리 - 토큰: ${token?.substring(0, 20)}...');

      if (token == null) {
        throw Exception('로그인이 필요합니다.');
      }

      final url = '$baseUrl/api/guard/management';
      print('[DEBUG] 보호자 관리 - 요청 URL: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('[DEBUG] 보호자 관리 - 응답 상태코드: ${response.statusCode}');
      print('[DEBUG] 보호자 관리 - 응답 본문: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        print('[DEBUG] 보호자 관리 - 파싱된 데이터: $responseData');
        return responseData as Map<String, dynamic>;
      } else if (response.statusCode == 401) {
        throw Exception('인증이 만료되었습니다. 다시 로그인해주세요.');
      } else {
        throw Exception('관리 데이터를 불러올 수 없습니다. 상태코드: ${response.statusCode}');
      }
    } catch (e) {
      print('[DEBUG] 보호자 관리 - 에러 발생: $e');
      rethrow;
    }
  }

  // 피보호자용 - 관리 페이지 데이터 (보호자 목록 + 요청 관리)
  static Future<Map<String, dynamic>> getWardManagementData() async {
    try {
      final token = await TokenManager.getAccessToken();
      print('[DEBUG] 피보호자 관리 - 토큰: ${token?.substring(0, 20)}...');

      if (token == null) {
        throw Exception('로그인이 필요합니다.');
      }

      final url = '$baseUrl/api/user/management';
      print('[DEBUG] 피보호자 관리 - 요청 URL: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('[DEBUG] 피보호자 관리 - 응답 상태코드: ${response.statusCode}');
      print('[DEBUG] 피보호자 관리 - 응답 본문: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        print('[DEBUG] 피보호자 관리 - 파싱된 데이터: $responseData');
        return responseData as Map<String, dynamic>;
      } else if (response.statusCode == 401) {
        throw Exception('인증이 만료되었습니다. 다시 로그인해주세요.');
      } else {
        throw Exception('관리 데이터를 불러올 수 없습니다. 상태코드: ${response.statusCode}');
      }
    } catch (e) {
      print('[DEBUG] 피보호자 관리 - 에러 발생: $e');
      rethrow;
    }
  }

  // 보호자용 - 피보호자 검색
  static Future<Map<String, dynamic>?> searchWard(String userId) async {
    try {
      final token = await TokenManager.getAccessToken();
      print('[DEBUG] 피보호자 검색 - 토큰: ${token?.substring(0, 20)}...');

      if (token == null) {
        throw Exception('로그인이 필요합니다.');
      }

      final url = '$baseUrl/api/guard/search-ward?userId=$userId';
      print('[DEBUG] 피보호자 검색 - 요청 URL: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('[DEBUG] 피보호자 검색 - 응답 상태코드: ${response.statusCode}');
      print('[DEBUG] 피보호자 검색 - 응답 본문: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        print('[DEBUG] 피보호자 검색 - 파싱된 데이터: $responseData');
        return responseData as Map<String, dynamic>;
      } else if (response.statusCode == 404) {
        // 검색 결과 없음
        return null;
      } else if (response.statusCode == 401) {
        throw Exception('인증이 만료되었습니다. 다시 로그인해주세요.');
      } else {
        throw Exception('검색에 실패했습니다. 상태코드: ${response.statusCode}');
      }
    } catch (e) {
      print('[DEBUG] 피보호자 검색 - 에러 발생: $e');
      rethrow;
    }
  }

  // 피보호자용 - 보호자 검색
  static Future<Map<String, dynamic>?> searchGuard(String userId) async {
    try {
      final token = await TokenManager.getAccessToken();
      print('[DEBUG] 보호자 검색 - 토큰: ${token?.substring(0, 20)}...');

      if (token == null) {
        throw Exception('로그인이 필요합니다.');
      }

      final url = '$baseUrl/api/user/search-guard?userId=$userId';
      print('[DEBUG] 보호자 검색 - 요청 URL: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('[DEBUG] 보호자 검색 - 응답 상태코드: ${response.statusCode}');
      print('[DEBUG] 보호자 검색 - 응답 본문: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        print('[DEBUG] 보호자 검색 - 파싱된 데이터: $responseData');
        return responseData as Map<String, dynamic>;
      } else if (response.statusCode == 404) {
        // 검색 결과 없음
        return null;
      } else if (response.statusCode == 401) {
        throw Exception('인증이 만료되었습니다. 다시 로그인해주세요.');
      } else {
        throw Exception('검색에 실패했습니다. 상태코드: ${response.statusCode}');
      }
    } catch (e) {
      print('[DEBUG] 보호자 검색 - 에러 발생: $e');
      rethrow;
    }
  }

  // 보호자용 - 피보호자에게 동행 요청 전송
  static Future<String> sendWardRequest(String receiverUserId) async {
    try {
      final token = await TokenManager.getAccessToken();
      print('[DEBUG] 피보호자 요청 - 토큰: ${token?.substring(0, 20)}...');

      if (token == null) {
        throw Exception('로그인이 필요합니다.');
      }

      final url = '$baseUrl/api/guard/enroll-wards';
      print('[DEBUG] 피보호자 요청 - 요청 URL: $url');

      final requestBody = {'receiverUserId': receiverUserId};
      print('[DEBUG] 피보호자 요청 - 요청 본문: $requestBody');

      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(requestBody),
      );

      print('[DEBUG] 피보호자 요청 - 응답 상태코드: ${response.statusCode}');
      print('[DEBUG] 피보호자 요청 - 응답 본문: ${response.body}');

      if (response.statusCode == 200) {
        // 응답이 단순 문자열인 경우
        final responseText = response.body.replaceAll('"', ''); // 따옴표 제거
        print('[DEBUG] 피보호자 요청 - 성공 메시지: $responseText');
        return responseText;
      } else if (response.statusCode == 401) {
        throw Exception('인증이 만료되었습니다. 다시 로그인해주세요.');
      } else if (response.statusCode == 400) {
        throw Exception('잘못된 요청입니다. 응답: ${response.body}');
      } else {
        throw Exception('요청 전송에 실패했습니다. 상태코드: ${response.statusCode}');
      }
    } catch (e) {
      print('[DEBUG] 피보호자 요청 - 에러 발생: $e');
      rethrow;
    }
  }

  // 피보호자용 - 보호자에게 동행 요청 전송
  static Future<String> sendGuardRequest(String receiverUserId) async {
    try {
      final token = await TokenManager.getAccessToken();
      print('[DEBUG] 보호자 요청 - 토큰: ${token?.substring(0, 20)}...');

      if (token == null) {
        throw Exception('로그인이 필요합니다.');
      }

      final url = '$baseUrl/api/user/enroll-guard';
      print('[DEBUG] 보호자 요청 - 요청 URL: $url');

      final requestBody = {'receiverUserId': receiverUserId};
      print('[DEBUG] 보호자 요청 - 요청 본문: $requestBody');

      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(requestBody),
      );

      print('[DEBUG] 보호자 요청 - 응답 상태코드: ${response.statusCode}');
      print('[DEBUG] 보호자 요청 - 응답 본문: ${response.body}');

      if (response.statusCode == 200) {
        // 응답이 단순 문자열인 경우
        final responseText = response.body.replaceAll('"', ''); // 따옴표 제거
        print('[DEBUG] 보호자 요청 - 성공 메시지: $responseText');
        return responseText;
      } else if (response.statusCode == 401) {
        throw Exception('인증이 만료되었습니다. 다시 로그인해주세요.');
      } else if (response.statusCode == 400) {
        throw Exception('잘못된 요청입니다. 응답: ${response.body}');
      } else {
        throw Exception('요청 전송에 실패했습니다. 상태코드: ${response.statusCode}');
      }
    } catch (e) {
      print('[DEBUG] 보호자 요청 - 에러 발생: $e');
      rethrow;
    }
  }

  // 보호자용 - 요청 수락/거절
  static Future<String> updateRequestStatus(
    int requestId,
    String status,
  ) async {
    try {
      final token = await TokenManager.getAccessToken();
      print('[DEBUG] 요청 상태 변경 - 토큰: ${token?.substring(0, 20)}...');

      if (token == null) {
        throw Exception('로그인이 필요합니다.');
      }

      final url = '$baseUrl/api/guard/$requestId/status';
      print('[DEBUG] 요청 상태 변경 - 요청 URL: $url');
      print('[DEBUG] 요청 상태 변경 - requestId: $requestId, status: $status');

      final response = await http.patch(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(status), // 단순 문자열로 전송
      );

      print('[DEBUG] 요청 상태 변경 - 응답 상태코드: ${response.statusCode}');
      print('[DEBUG] 요청 상태 변경 - 응답 본문: ${response.body}');

      if (response.statusCode == 200) {
        // 응답이 단순 문자열인 경우
        final responseText = response.body.replaceAll('"', ''); // 따옴표 제거
        print('[DEBUG] 요청 상태 변경 - 성공 메시지: $responseText');
        return responseText;
      } else if (response.statusCode == 401) {
        throw Exception('인증이 만료되었습니다. 다시 로그인해주세요.');
      } else if (response.statusCode == 400) {
        throw Exception('잘못된 요청입니다. 응답: ${response.body}');
      } else {
        throw Exception('요청 처리에 실패했습니다. 상태코드: ${response.statusCode}');
      }
    } catch (e) {
      print('[DEBUG] 요청 상태 변경 - 에러 발생: $e');
      rethrow;
    }
  }

  // 피보호자용 - 요청 수락/거절 (같은 엔드포인트 구조)
  static Future<String> updateWardRequestStatus(
    int requestId,
    String status,
  ) async {
    try {
      final token = await TokenManager.getAccessToken();
      print('[DEBUG] 피보호자 요청 상태 변경 - 토큰: ${token?.substring(0, 20)}...');

      if (token == null) {
        throw Exception('로그인이 필요합니다.');
      }

      final url = '$baseUrl/api/user/$requestId/status';
      print('[DEBUG] 피보호자 요청 상태 변경 - 요청 URL: $url');
      print('[DEBUG] 피보호자 요청 상태 변경 - requestId: $requestId, status: $status');

      final response = await http.patch(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(status), // 단순 문자열로 전송
      );

      print('[DEBUG] 피보호자 요청 상태 변경 - 응답 상태코드: ${response.statusCode}');
      print('[DEBUG] 피보호자 요청 상태 변경 - 응답 본문: ${response.body}');

      if (response.statusCode == 200) {
        // 응답이 단순 문자열인 경우
        final responseText = response.body.replaceAll('"', ''); // 따옴표 제거
        print('[DEBUG] 피보호자 요청 상태 변경 - 성공 메시지: $responseText');
        return responseText;
      } else if (response.statusCode == 401) {
        throw Exception('인증이 만료되었습니다. 다시 로그인해주세요.');
      } else if (response.statusCode == 400) {
        throw Exception('잘못된 요청입니다. 응답: ${response.body}');
      } else {
        throw Exception('요청 처리에 실패했습니다. 상태코드: ${response.statusCode}');
      }
    } catch (e) {
      print('[DEBUG] 피보호자 요청 상태 변경 - 에러 발생: $e');
      rethrow;
    }
  }

  static Future<void> logout() async {
    await TokenManager.clearTokens();
  }

  // Refresh Token 존재 여부 확인
  static Future<bool> hasRefreshToken() async {
    return await TokenManager.hasRefreshToken();
  }

  // 자동 로그인 시도
  static Future<Map<String, dynamic>?> tryAutoLogin() async {
    final autoLoginEnabled = await TokenManager.getAutoLogin();
    if (!autoLoginEnabled) return null;

    final hasToken = await TokenManager.hasRefreshToken();
    if (!hasToken) return null;

    try {
      final response = await reissueToken();
      final userInfo = await TokenManager.getUserInfo();
      response['userType'] = userInfo['userType'];
      response['userId'] = userInfo['userId'];
      response['username'] = userInfo['username'];
      return response;
    } catch (e) {
      await TokenManager.clearTokens();
      return null;
    }
  }

  // 피보호자 홈 화면 데이터 조회
  static Future<HomeData> getWardHomeData() async {
    // 사용자 정보 확인
    final userInfo = await TokenManager.getUserInfo();

    // userType이 ROLE_GUARD인 경우 빈 데이터 반환
    if (userInfo['userType'] == 'ROLE_GUARD') {
      return HomeData(
        consecutiveRecordingDays: 0,
        weeklyStamps: [],
        diaryList: [],
      );
    }

    final accessToken = await TokenManager.getAccessToken();
    if (accessToken == null) {
      throw Exception('Access Token이 없습니다. 로그인이 필요합니다.');
    }

    try {
      final url = '$baseUrl/api/ward/home';
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return HomeData.fromJson(responseData);
      } else if (response.statusCode == 401) {
        // 토큰 만료 시 재발급 시도
        await reissueToken();
        final newAccessToken = await TokenManager.getAccessToken();

        final retryResponse = await http.get(
          Uri.parse(url),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $newAccessToken',
          },
        );

        if (retryResponse.statusCode == 200) {
          final responseData = jsonDecode(retryResponse.body);
          return HomeData.fromJson(responseData);
        } else {
          throw Exception(
            '홈 데이터 조회 실패: Status Code ${retryResponse.statusCode}',
          );
        }
      } else {
        throw Exception('홈 데이터 조회 실패: Status Code ${response.statusCode}');
      }
    } catch (e) {
      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection refused')) {
        throw Exception('서버에 연결할 수 없습니다. 서버가 실행 중인지 확인해주세요.');
      }
      rethrow;
    }
  }

  // 아이디 중복 확인 API
  static Future<bool> checkUserIdExists(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/$userId/exists'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return responseData['exist'] ?? false;
      } else {
        throw Exception('아이디 중복 확인 실패: Status Code ${response.statusCode}');
      }
    } catch (e) {
      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection refused')) {
        throw Exception('서버에 연결할 수 없습니다. 서버가 실행 중인지 확인해주세요.');
      }
      rethrow;
    }
  }

  // 음성 파일 저장 API
  static Future<Map<String, dynamic>> saveAudioFile(String filePath) async {
    print('[DEBUG] saveAudioFile 시작, filePath: $filePath');

    final accessToken = await TokenManager.getAccessToken();
    print('[DEBUG] AccessToken 조회 결과: ${accessToken != null ? "있음" : "없음"}');

    if (accessToken == null) {
      print('[DEBUG] AccessToken이 null, 로그인 필요');
      throw Exception('Access Token이 없습니다. 로그인이 필요합니다.');
    }

    try {
      final file = File(filePath);
      final fileExists = await file.exists();
      print('[DEBUG] 파일 존재 여부: $fileExists');

      if (!fileExists) {
        print('[DEBUG] 파일이 존재하지 않음: $filePath');
        throw Exception('음성 파일이 존재하지 않습니다.');
      }

      final fileSize = await file.length();
      print('[DEBUG] 파일 크기: $fileSize bytes');

      final url = '$baseUrl/api/ward/audio/save';
      print('[DEBUG] 요청 URL: $url');

      final request = http.MultipartRequest('POST', Uri.parse(url));

      // 헤더 추가
      request.headers.addAll({'Authorization': 'Bearer $accessToken'});
      print('[DEBUG] 헤더 설정 완료');

      // 음성 파일 추가
      print('[DEBUG] MultipartFile 생성 시작');

      // UI 업데이트를 위한 짧은 지연
      await Future.delayed(const Duration(milliseconds: 100));

      request.files.add(
        await http.MultipartFile.fromPath('audioFile', filePath),
      );
      print('[DEBUG] MultipartFile 추가 완료');

      // 전송 전 UI 업데이트를 위한 짧은 지연
      await Future.delayed(const Duration(milliseconds: 100));

      print('[DEBUG] HTTP 요청 전송 시작');
      final response = await request.send();
      print('[DEBUG] HTTP 응답 수신 완료, Status Code: ${response.statusCode}');

      final responseBody = await response.stream.bytesToString();
      print('[DEBUG] 응답 본문: $responseBody');

      if (response.statusCode == 200) {
        print('[DEBUG] 요청 성공');
        final responseData = jsonDecode(responseBody);
        print('[DEBUG] JSON 파싱 완료: $responseData');
        return responseData;
      } else if (response.statusCode == 401) {
        print('[DEBUG] 토큰 만료, 재발급 시도');
        // 토큰 만료 시 재발급 시도
        await reissueToken();
        final newAccessToken = await TokenManager.getAccessToken();
        print(
          '[DEBUG] 새 AccessToken 획득: ${newAccessToken != null ? "성공" : "실패"}',
        );

        final retryRequest = http.MultipartRequest('POST', Uri.parse(url));
        retryRequest.headers.addAll({
          'Authorization': 'Bearer $newAccessToken',
        });

        // UI 업데이트를 위한 짧은 지연
        await Future.delayed(const Duration(milliseconds: 100));

        retryRequest.files.add(
          await http.MultipartFile.fromPath('audioFile', filePath),
        );

        // 재시도 전송 전 UI 업데이트를 위한 짧은 지연
        await Future.delayed(const Duration(milliseconds: 100));

        print('[DEBUG] 재시도 요청 전송');
        final retryResponse = await retryRequest.send();
        print('[DEBUG] 재시도 응답: ${retryResponse.statusCode}');

        final retryResponseBody = await retryResponse.stream.bytesToString();
        print('[DEBUG] 재시도 응답 본문: $retryResponseBody');

        if (retryResponse.statusCode == 200) {
          final responseData = jsonDecode(retryResponseBody);
          print('[DEBUG] 재시도 성공: $responseData');
          return responseData;
        } else {
          print('[DEBUG] 재시도 실패: ${retryResponse.statusCode}');
          throw Exception(
            '음성 파일 저장 실패: Status Code ${retryResponse.statusCode}',
          );
        }
      } else if (response.statusCode == 400) {
        print('[DEBUG] 잘못된 요청 (400)');
        throw Exception('오디오 파일이 비어있거나 잘못된 형식입니다.');
      } else {
        print('[DEBUG] 기타 오류: ${response.statusCode}');
        throw Exception('음성 파일 저장 실패: Status Code ${response.statusCode}');
      }
    } catch (e) {
      print('[DEBUG] saveAudioFile 예외 발생: $e');
      print('[DEBUG] 예외 타입: ${e.runtimeType}');

      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection refused')) {
        print('[DEBUG] 네트워크 연결 오류');
        throw Exception('서버에 연결할 수 없습니다. 서버가 실행 중인지 확인해주세요.');
      }
      rethrow;
    }
  }

  // 음성 재생 및 텍스트 조회 API
  static Future<Map<String, dynamic>> getAudioDetails(int audioId) async {
    final accessToken = await TokenManager.getAccessToken();

    if (accessToken == null) {
      throw Exception('Access Token이 없습니다. 로그인이 필요합니다.');
    }

    try {
      final url = '$baseUrl/api/ward/audio/$audioId';

      final response = await http.get(
        Uri.parse(url),
        headers: {'Authorization': 'Bearer $accessToken'},
      );

      if (response.statusCode == 200) {
        // multipart/form-data 응답 파싱
        final contentType = response.headers['content-type'] ?? '';
        if (contentType.contains('multipart/form-data')) {
          return await _parseMultipartResponse(response.bodyBytes, contentType);
        } else {
          // JSON 응답인 경우
          return jsonDecode(response.body);
        }
      } else if (response.statusCode == 401) {
        // 토큰 만료 시 재발급 시도
        await reissueToken();
        final newAccessToken = await TokenManager.getAccessToken();

        final retryResponse = await http.get(
          Uri.parse(url),
          headers: {'Authorization': 'Bearer $newAccessToken'},
        );

        if (retryResponse.statusCode == 200) {
          final contentType = retryResponse.headers['content-type'] ?? '';
          if (contentType.contains('multipart/form-data')) {
            return await _parseMultipartResponse(
              retryResponse.bodyBytes,
              contentType,
            );
          } else {
            return jsonDecode(retryResponse.body);
          }
        } else {
          throw Exception(
            '음성 데이터 조회 실패: Status Code ${retryResponse.statusCode}',
          );
        }
      } else {
        throw Exception('음성 데이터 조회 실패: Status Code ${response.statusCode}');
      }
    } catch (e) {
      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection refused')) {
        throw Exception('서버에 연결할 수 없습니다. 서버가 실행 중인지 확인해주세요.');
      }
      rethrow;
    }
  }

  // Multipart 응답 파싱 헬퍼 메서드 (최적화됨)
  static Future<Map<String, dynamic>> _parseMultipartResponse(
    List<int> bodyBytes,
    String contentType,
  ) async {
    try {
      // Content-Type에서 boundary 추출
      final boundary = contentType.split('boundary=')[1];
      final Map<String, dynamic> result = {};

      // boundary를 바이트로 검색 (더 효율적인 방식)
      final boundaryBytes = utf8.encode('--$boundary');
      final crlfBytes = utf8.encode('\r\n\r\n');

      int currentIndex = 0;

      while (currentIndex < bodyBytes.length) {
        // 다음 boundary 찾기
        int boundaryIndex = _findBytesInList(
          bodyBytes,
          boundaryBytes,
          currentIndex,
        );
        if (boundaryIndex == -1) break;

        // boundary 다음 부분 찾기
        int nextBoundaryIndex = _findBytesInList(
          bodyBytes,
          boundaryBytes,
          boundaryIndex + boundaryBytes.length,
        );
        if (nextBoundaryIndex == -1) {
          nextBoundaryIndex = bodyBytes.length;
        }

        // 현재 파트 추출
        final partBytes = bodyBytes.sublist(
          boundaryIndex + boundaryBytes.length,
          nextBoundaryIndex,
        );

        // 헤더와 본문 분리
        final headerEndIndex = _findBytesInList(partBytes, crlfBytes, 0);
        if (headerEndIndex == -1) {
          currentIndex = nextBoundaryIndex;
          continue;
        }

        final headerBytes = partBytes.sublist(0, headerEndIndex);
        final bodyPartBytes = partBytes.sublist(
          headerEndIndex + crlfBytes.length,
        );

        final headerString = utf8.decode(headerBytes);

        // Content-Type 확인 (오디오 파일 감지용)
        final contentTypeMatch = RegExp(
          r'Content-Type:\s*([^\r\n]+)',
        ).firstMatch(headerString);
        final contentType = contentTypeMatch?.group(1)?.trim() ?? '';

        // Content-Disposition에서 name 추출 (정규식 최적화)
        final nameMatch = RegExp(r'name="([^"]+)"').firstMatch(headerString);
        final fieldName = nameMatch?.group(1) ?? '';

        print('[DEBUG] Multipart 필드 발견: $fieldName');
        print('[DEBUG] Content-Type: $contentType');
        print('[DEBUG] 본문 크기: ${bodyPartBytes.length} bytes');

        if (fieldName == 'title' || fieldName == 'content') {
          final bodyString = utf8.decode(bodyPartBytes).trim();
          print(
            '[DEBUG] $fieldName 필드 내용: ${bodyString.substring(0, bodyString.length > 100 ? 100 : bodyString.length)}...',
          );
          try {
            result[fieldName] = jsonDecode(bodyString);
          } catch (e) {
            result[fieldName] = bodyString;
          }
        } else if (fieldName == 'audio' || contentType.startsWith('audio/')) {
          // 'audio' 필드이거나 Content-Type이 audio/로 시작하는 경우 오디오 데이터로 처리
          print(
            '[DEBUG] 🎵 오디오 필드 발견! 크기: ${bodyPartBytes.length} bytes, 타입: $contentType',
          );
          result['audioData'] = bodyPartBytes;
        } else {
          print('[DEBUG] 알 수 없는 필드: $fieldName (Content-Type: $contentType)');
        }

        currentIndex = nextBoundaryIndex;
      }

      return result;
    } catch (e) {
      throw Exception('응답 파싱 오류: $e');
    }
  }

  // 바이트 배열에서 특정 바이트 패턴 찾기
  static int _findBytesInList(
    List<int> haystack,
    List<int> needle,
    int startIndex,
  ) {
    for (int i = startIndex; i <= haystack.length - needle.length; i++) {
      bool found = true;
      for (int j = 0; j < needle.length; j++) {
        if (haystack[i + j] != needle[j]) {
          found = false;
          break;
        }
      }
      if (found) return i;
    }
    return -1;
  }

  // 음성 녹음 문장 분석 피드백 조회 API
  static Future<Map<String, dynamic>> getSentenceFeedback(int audioId) async {
    print('[DEBUG] getSentenceFeedback 시작, audioId: $audioId');

    final accessToken = await TokenManager.getAccessToken();
    print('[DEBUG] AccessToken 조회 결과: ${accessToken != null ? "있음" : "없음"}');

    if (accessToken == null) {
      print('[DEBUG] AccessToken이 null, 로그인 필요');
      throw Exception('Access Token이 없습니다. 로그인이 필요합니다.');
    }

    try {
      final url = '$baseUrl/api/ward/audio/sentence/feedback/$audioId';
      print('[DEBUG] 요청 URL: $url');

      final response = await http
          .get(
            Uri.parse(url),
            headers: {
              'Authorization': 'Bearer $accessToken',
              'Content-Type': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 180));

      print('[DEBUG] 응답 Status Code: ${response.statusCode}');
      print('[DEBUG] 응답 Body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return responseData;
      } else {
        throw Exception('문장 분석 피드백 조회 실패: Status Code ${response.statusCode}');
      }
    } catch (e) {
      print('[DEBUG] getSentenceFeedback 오류: $e');
      if (e.toString().contains('TimeoutException')) {
        throw Exception('피드백 분석에 시간이 오래 걸리고 있습니다. 잠시 후 다시 시도해주세요.');
      } else if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection refused')) {
        throw Exception('서버에 연결할 수 없습니다. 서버가 실행 중인지 확인해주세요.');
      }
      rethrow;
    }
  }

  // 따라말하기 완료 API
  static Future<void> completeSpeechPractice(int audioId) async {
    print('[DEBUG] completeSpeechPractice 시작, audioId: $audioId');
    final accessToken = await TokenManager.getAccessToken();
    if (accessToken == null) {
      throw Exception('Access Token이 없습니다. 로그인이 필요합니다.');
    }

    try {
      final url = '$baseUrl/api/ward/audio/$audioId/complete-speech';
      print('[DEBUG] 따라말하기 완료 요청 URL: $url');

      final response = await http.patch(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      print('[DEBUG] 따라말하기 완료 API 응답: ${response.statusCode}');
      print('[DEBUG] 따라말하기 완료 응답 내용: ${response.body}');

      if (response.statusCode == 200) {
        print('[DEBUG] 따라말하기 완료 성공');
      } else {
        throw Exception('따라말하기 완료 실패: Status Code ${response.statusCode}');
      }
    } catch (e) {
      print('[DEBUG] 따라말하기 완료 API 호출 실패: $e');
      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection refused')) {
        throw Exception('서버에 연결할 수 없습니다. 서버가 실행 중인지 확인해주세요.');
      }
      rethrow;
    }
  }

  // 음성 최종 피드백 리포트 조회 API
  static Future<Map<String, dynamic>> getFinalReport(int audioId) async {
    print('[DEBUG] getFinalReport 시작, audioId: $audioId');

    final accessToken = await TokenManager.getAccessToken();
    print('[DEBUG] AccessToken 조회 결과: ${accessToken != null ? "있음" : "없음"}');

    if (accessToken == null) {
      print('[DEBUG] AccessToken이 null, 로그인 필요');
      throw Exception('Access Token이 없습니다. 로그인이 필요합니다.');
    }

    try {
      final url = '$baseUrl/api/ward/audio/finalReport/$audioId';
      print('[DEBUG] 요청 URL: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      print('[DEBUG] 응답 Status Code: ${response.statusCode}');
      print('[DEBUG] 응답 Body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return responseData;
      } else if (response.statusCode == 400) {
        // 피드백할 내용이 없을 때
        final errorData = jsonDecode(response.body);
        if (errorData['code'] == 'INVALID_ARGUMENT') {
          return {'finalFeedbacks': null, 'error': errorData['message']};
        }
        throw Exception('최종 리포트 조회 실패: ${errorData['message']}');
      } else {
        throw Exception('최종 리포트 조회 실패: Status Code ${response.statusCode}');
      }
    } catch (e) {
      print('[DEBUG] getFinalReport 오류: $e');
      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection refused')) {
        throw Exception('서버에 연결할 수 없습니다. 서버가 실행 중인지 확인해주세요.');
      }
      rethrow;
    }
  }

  // 피보호자용 - 음성파일 분석결과 리포트 조회 API
  static Future<Map<String, dynamic>> getWardSelfAnalysisReport(
    int audioId,
  ) async {
    try {
      final token = await TokenManager.getAccessToken();
      print('[DEBUG] 피보호자 분석 리포트 - 토큰: ${token?.substring(0, 20)}...');

      if (token == null) {
        throw Exception('로그인이 필요합니다.');
      }

      final url = '$baseUrl/api/ward/audio/report/$audioId';
      print('[DEBUG] 피보호자 분석 리포트 - 요청 URL: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('[DEBUG] 피보호자 분석 리포트 - 응답 상태코드: ${response.statusCode}');
      print('[DEBUG] 피보호자 분석 리포트 - 응답 본문: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        print('[DEBUG] 피보호자 분석 리포트 - 파싱된 데이터: $responseData');
        return responseData as Map<String, dynamic>;
      } else if (response.statusCode == 401) {
        throw Exception('인증이 만료되었습니다. 다시 로그인해주세요.');
      } else if (response.statusCode == 404) {
        throw Exception('분석 데이터가 없습니다.');
      } else {
        throw Exception('분석 리포트를 불러올 수 없습니다. 상태코드: ${response.statusCode}');
      }
    } catch (e) {
      print('[DEBUG] 피보호자 분석 리포트 - 에러 발생: $e');
      rethrow;
    }
  }

  // 보호자용 - 현재 선택된 피보호자의 분석 결과 리포트 조회 API
  static Future<Map<String, dynamic>> getWardAnalysisReport() async {
    try {
      final token = await TokenManager.getAccessToken();
      print('[DEBUG] 분석 리포트 - 토큰: ${token?.substring(0, 20)}...');

      if (token == null) {
        throw Exception('로그인이 필요합니다.');
      }

      final url = '$baseUrl/api/guard/report';
      print('[DEBUG] 분석 리포트 - 요청 URL: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('[DEBUG] 분석 리포트 - 응답 상태코드: ${response.statusCode}');
      print('[DEBUG] 분석 리포트 - 응답 본문: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        print('[DEBUG] 분석 리포트 - 파싱된 데이터: $responseData');
        return responseData as Map<String, dynamic>;
      } else if (response.statusCode == 401) {
        throw Exception('인증이 만료되었습니다. 다시 로그인해주세요.');
      } else if (response.statusCode == 404) {
        throw Exception('분석 데이터가 없습니다.');
      } else {
        throw Exception('분석 리포트를 불러올 수 없습니다. 상태코드: ${response.statusCode}');
      }
    } catch (e) {
      print('[DEBUG] 분석 리포트 - 에러 발생: $e');
      rethrow;
    }
  }

  // 보호자용 - 피보호자 찌르기 API
  static Future<String> pokeWard(String wardUserId, String message) async {
    try {
      final token = await TokenManager.getAccessToken();
      print('[DEBUG] 찌르기 - 토큰: ${token?.substring(0, 20)}...');

      if (token == null) {
        throw Exception('로그인이 필요합니다.');
      }

      final url = '$alarmUrl/api/v1/notifications/guardian-nudge/$wardUserId';
      print('[DEBUG] 찌르기 - 요청 URL: $url');

      final requestBody = {'wardUserId': wardUserId, 'message': message};
      print('[DEBUG] 찌르기 - 요청 본문: $requestBody');

      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(requestBody),
      );

      print('[DEBUG] 찌르기 - 응답 상태코드: ${response.statusCode}');
      print('[DEBUG] 찌르기 - 응답 본문: ${response.body}');

      if (response.statusCode == 200) {
        final responseText = response.body.replaceAll('"', '');
        print('[DEBUG] 찌르기 - 성공 메시지: $responseText');
        return responseText;
      } else if (response.statusCode == 401) {
        throw Exception('인증이 만료되었습니다. 다시 로그인해주세요.');
      } else if (response.statusCode == 400) {
        throw Exception('잘못된 요청입니다. 응답: ${response.body}');
      } else {
        throw Exception('찌르기 전송에 실패했습니다. 상태코드: ${response.statusCode}');
      }
    } catch (e) {
      print('[DEBUG] 찌르기 - 에러 발생: $e');
      rethrow;
    }
  }

  // 보호자용 - 피보호자 선택 API
  static Future<String> selectWard(String wardId) async {
    try {
      final token = await TokenManager.getAccessToken();
      print('[DEBUG] 피보호자 선택 - 토큰: ${token?.substring(0, 20)}...');

      if (token == null) {
        throw Exception('로그인이 필요합니다.');
      }

      final url = '$baseUrl/api/guard/selectWard/$wardId';
      print('[DEBUG] 피보호자 선택 - 요청 URL: $url');

      final response = await http.patch(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print(wardId);

      print('[DEBUG] 피보호자 선택 - 응답 상태코드: ${response.statusCode}');
      print('[DEBUG] 피보호자 선택 - 응답 본문: ${response.body}');

      if (response.statusCode == 200) {
        final responseText = response.body.replaceAll('"', '');
        print('[DEBUG] 피보호자 선택 - 성공 메시지: $responseText');
        return responseText;
      } else if (response.statusCode == 401) {
        throw Exception('인증이 만료되었습니다. 다시 로그인해주세요.');
      } else if (response.statusCode == 400) {
        throw Exception('잘못된 요청입니다. 응답: ${response.body}');
      } else {
        throw Exception('피보호자 선택에 실패했습니다. 상태코드: ${response.statusCode}');
      }
    } catch (e) {
      print('[DEBUG] 피보호자 선택 - 에러 발생: $e');
      rethrow;
    }
  }

  // 따라 말하기 수행 API
  static Future<Map<String, dynamic>> submitSpeakingSentence(
    String filePath,
    String sentence,
  ) async {
    print(
      '[DEBUG] submitSpeakingSentence 시작, filePath: $filePath, sentence: $sentence',
    );

    final accessToken = await TokenManager.getAccessToken();
    print('[DEBUG] AccessToken 조회 결과: ${accessToken != null ? "있음" : "없음"}');

    if (accessToken == null) {
      print('[DEBUG] AccessToken이 null, 로그인 필요');
      throw Exception('Access Token이 없습니다. 로그인이 필요합니다.');
    }

    try {
      final file = File(filePath);
      final fileExists = await file.exists();
      print('[DEBUG] 파일 존재 여부: $fileExists');

      if (!fileExists) {
        print('[DEBUG] 파일이 존재하지 않음: $filePath');
        throw Exception('음성 파일이 존재하지 않습니다.');
      }

      final fileSize = await file.length();
      print('[DEBUG] 파일 크기: $fileSize bytes');

      final url = '$baseUrl/api/ward/audio/speak/sentence';
      print('[DEBUG] 요청 URL: $url');

      final request = http.MultipartRequest('POST', Uri.parse(url));

      // 헤더 추가
      request.headers.addAll({'Authorization': 'Bearer $accessToken'});
      print('[DEBUG] 헤더 설정 완료');

      // 음성 파일과 문장 추가
      print('[DEBUG] MultipartFile 생성 시작');

      // UI 업데이트를 위한 짧은 지연
      await Future.delayed(const Duration(milliseconds: 100));

      request.files.add(
        await http.MultipartFile.fromPath('audioFile', filePath),
      );
      request.fields['sentence'] = sentence;
      print('[DEBUG] MultipartFile 및 sentence 필드 추가 완료');

      // 전송 전 UI 업데이트를 위한 짧은 지연
      await Future.delayed(const Duration(milliseconds: 100));

      print('[DEBUG] HTTP 요청 전송 시작');
      final response = await request.send();
      print('[DEBUG] HTTP 응답 수신 완료, Status Code: ${response.statusCode}');

      final responseBody = await response.stream.bytesToString();
      print('[DEBUG] 응답 본문: $responseBody');

      if (response.statusCode == 200) {
        print('[DEBUG] 요청 성공');
        final responseData = jsonDecode(responseBody);
        print('[DEBUG] JSON 파싱 완료: $responseData');
        return responseData;
      } else if (response.statusCode == 401) {
        print('[DEBUG] 토큰 만료, 재발급 시도');
        // 토큰 만료 시 재발급 시도
        await reissueToken();
        final newAccessToken = await TokenManager.getAccessToken();
        print(
          '[DEBUG] 새 AccessToken 획득: ${newAccessToken != null ? "성공" : "실패"}',
        );

        final retryRequest = http.MultipartRequest('POST', Uri.parse(url));
        retryRequest.headers.addAll({
          'Authorization': 'Bearer $newAccessToken',
        });

        // UI 업데이트를 위한 짧은 지연
        await Future.delayed(const Duration(milliseconds: 100));

        retryRequest.files.add(
          await http.MultipartFile.fromPath('audioFile', filePath),
        );
        retryRequest.fields['sentence'] = sentence;

        // 재시도 전송 전 UI 업데이트를 위한 짧은 지연
        await Future.delayed(const Duration(milliseconds: 100));

        print('[DEBUG] 재시도 요청 전송');
        final retryResponse = await retryRequest.send();
        print('[DEBUG] 재시도 응답: ${retryResponse.statusCode}');

        final retryResponseBody = await retryResponse.stream.bytesToString();
        print('[DEBUG] 재시도 응답 본문: $retryResponseBody');

        if (retryResponse.statusCode == 200) {
          final responseData = jsonDecode(retryResponseBody);
          print('[DEBUG] 재시도 성공: $responseData');
          return responseData;
        } else {
          print('[DEBUG] 재시도 실패: ${retryResponse.statusCode}');
          throw Exception(
            '따라 말하기 평가 실패: Status Code ${retryResponse.statusCode}',
          );
        }
      } else if (response.statusCode == 400) {
        print('[DEBUG] 잘못된 요청 (400)');
        throw Exception('오디오 파일이 비어있거나 잘못된 형식입니다.');
      } else {
        print('[DEBUG] 기타 오류: ${response.statusCode}');
        throw Exception('따라 말하기 평가 실패: Status Code ${response.statusCode}');
      }
    } catch (e) {
      print('[DEBUG] submitSpeakingSentence 예외 발생: $e');
      print('[DEBUG] 예외 타입: ${e.runtimeType}');

      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection refused')) {
        print('[DEBUG] 네트워크 연결 오류');
        throw Exception('서버에 연결할 수 없습니다. 서버가 실행 중인지 확인해주세요.');
      }
      rethrow;
    }
  }

  // 보호자 달력 기록 보기 API
  static Future<Map<String, dynamic>> getSupporterCalendarData() async {
    try {
      final token = await TokenManager.getAccessToken();
      if (token == null) {
        throw Exception('로그인이 필요합니다.');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/audio/calendar'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('[DEBUG] 보호자 달력 API 응답: ${response.statusCode}');
      print('[DEBUG] 달력 응답 내용: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return responseData;
      } else if (response.statusCode == 401) {
        throw Exception('인증이 만료되었습니다. 다시 로그인해주세요.');
      } else {
        throw Exception('달력 데이터 로드 실패: ${response.statusCode}');
      }
    } catch (e) {
      print('[DEBUG] 보호자 달력 API 오류: $e');
      rethrow;
    }
  }

  // 피보호자 특정 날짜의 일기 조회 API
  static Future<List<DiaryItem>> getWardDiariesByDate(DateTime date) async {
    // 사용자 정보 확인
    final userInfo = await TokenManager.getUserInfo();

    // userType이 ROLE_GUARD인 경우 빈 데이터 반환
    if (userInfo['userType'] == 'ROLE_GUARD') {
      return [];
    }

    final accessToken = await TokenManager.getAccessToken();
    if (accessToken == null) {
      throw Exception('Access Token이 없습니다. 로그인이 필요합니다.');
    }

    try {
      // 날짜를 YYYY-MM-DD 형식으로 변환
      final dateString = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      final url = '$baseUrl/api/ward/diaries?date=$dateString';
      
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        if (responseData is List) {
          return responseData.map((item) => DiaryItem.fromJson(item)).toList();
        } else {
          return [];
        }
      } else if (response.statusCode == 401) {
        // 토큰 만료 시 재발급 시도
        await reissueToken();
        final newAccessToken = await TokenManager.getAccessToken();

        final retryResponse = await http.get(
          Uri.parse(url),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $newAccessToken',
          },
        );

        if (retryResponse.statusCode == 200) {
          final responseData = jsonDecode(retryResponse.body);
          if (responseData is List) {
            return responseData.map((item) => DiaryItem.fromJson(item)).toList();
          } else {
            return [];
          }
        } else {
          throw Exception(
            '날짜별 일기 조회 실패: Status Code ${retryResponse.statusCode}',
          );
        }
      } else if (response.statusCode == 404) {
        // 해당 날짜에 일기가 없는 경우
        return [];
      } else {
        throw Exception('날짜별 일기 조회 실패: Status Code ${response.statusCode}');
      }
    } catch (e) {
      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection refused')) {
        throw Exception('서버에 연결할 수 없습니다. 서버가 실행 중인지 확인해주세요.');
      }
      rethrow;
    }
  }
}
