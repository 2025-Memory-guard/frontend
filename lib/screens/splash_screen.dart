import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/auth_service.dart';
import '../constants/app_colors.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAutoLogin();
  }

  Future<void> _checkAutoLogin() async {
    print('[DEBUG] 스플래시 화면 시작');

    // 짧은 딜레이로 스플래시 화면 표시
    await Future.delayed(const Duration(milliseconds: 500));
    print('[DEBUG] 딜레이 완료');

    if (!mounted) {
      print('[DEBUG] 위젯이 마운트되지 않음');
      return;
    }

    try {
      print('[DEBUG] 자동 로그인 시도 시작');
      // 자동 로그인 시도
      final loginResult = await AuthService.tryAutoLogin();
      print('[DEBUG] 자동 로그인 결과: $loginResult');

      if (loginResult != null) {
        // 자동 로그인 성공
        print(loginResult);
        final userType = loginResult['userType'] ?? 'ward';
        print('[DEBUG] 자동 로그인 성공, userType: $userType');

        if (mounted) {
          if (userType == 'ROLE_GUARD') {
            print('[DEBUG] 보호자로 이동: /supporter');
            context.go('/supporter');
          } else {
            print('[DEBUG] 일반 사용자로 이동: /main');
            context.go('/main');
          }
        }
      } else {
        // 자동 로그인 실패 또는 비활성화
        print('[DEBUG] 자동 로그인 실패, 로그인 화면으로 이동');
        if (mounted) {
          context.go('/login');
        }
      }
    } catch (e) {
      // 에러 발생시 로그인 화면으로
      print('[DEBUG] 자동 로그인 에러 발생: $e');
      if (mounted) {
        context.go('/login');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset("lib/assets/logoWhite.png"),
            const SizedBox(height: 20),
            Text(
              '소리동행',
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 40),
            Text(
              "오늘의 목소리를 기록하고\n 내일의 건강을 지켜요",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
