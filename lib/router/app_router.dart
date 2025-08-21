import 'package:go_router/go_router.dart';
import 'package:mental_care/screens/main_navigation_shell.dart';
import 'package:mental_care/screens/main_screen.dart';
import 'package:mental_care/screens/summary_screen.dart';
import 'package:mental_care/screens/record_screen.dart';
import 'package:mental_care/screens/record_fix_screen.dart';
import 'package:mental_care/screens/record_final_screen.dart';
import 'package:mental_care/screens/record_real_final_screen.dart';
import 'package:mental_care/screens/record_test_view.dart';
import 'package:mental_care/screens/repeat_screen.dart';
import 'package:mental_care/screens/supporter_navigation_shell.dart';
import 'package:mental_care/screens/supporter_main_screen.dart';
import 'package:mental_care/screens/supporter_analysis_screen.dart';
import 'package:mental_care/screens/supporter_calendar_screen.dart';
import 'package:mental_care/screens/supporter_setting_screen.dart';
import 'package:mental_care/screens/full_calendar_screen.dart';
import 'package:mental_care/screens/login_screen.dart';
import 'package:mental_care/screens/signup_screen.dart';
import 'package:mental_care/screens/unified_setting_screen.dart';
import 'package:mental_care/screens/user_type_screen.dart';
import 'package:mental_care/screens/name_input_screen.dart';
import 'package:mental_care/screens/id_input_screen.dart';
import 'package:mental_care/screens/password_input_screen.dart';
import 'package:mental_care/screens/companion_management_screen.dart';
import 'package:mental_care/screens/companion_search_screen.dart';
import 'package:mental_care/screens/companion_id_input_screen.dart';
import 'package:mental_care/screens/splash_screen.dart';
import 'package:mental_care/screens/notification_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    // 스플래시 화면 (자동 로그인 체크)
    GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
    // 로그인 화면
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    // 사용자 타입 선택 화면
    GoRoute(
      path: '/user-type',
      builder: (context, state) => const UserTypeScreen(),
    ),
    // 이름 입력 화면 (회원가입 첫 단계)
    GoRoute(
      path: '/name-input',
      builder: (context, state) {
        final userType = state.uri.queryParameters['type'] ?? 'user';
        return NameInputScreen(userType: userType);
      },
    ),
    // 동반자 ID 입력 화면 (보호자 회원가입 시)
    GoRoute(
      path: '/companion-id-input',
      builder: (context, state) {
        final userType = state.uri.queryParameters['type'] ?? 'supporter';
        final name = state.uri.queryParameters['name'] ?? '';
        return CompanionIdInputScreen(userType: userType, name: name);
      },
    ),
    // 아이디 입력 화면 (회원가입 두 번째 단계)
    GoRoute(
      path: '/id-input',
      builder: (context, state) {
        final userType = state.uri.queryParameters['type'] ?? 'user';
        final name = state.uri.queryParameters['name'] ?? '';
        return IdInputScreen(userType: userType, name: name);
      },
    ),
    // 비밀번호 입력 화면 (회원가입 세 번째 단계)
    GoRoute(
      path: '/password-input',
      builder: (context, state) {
        final userType = state.uri.queryParameters['type'] ?? 'user';
        final name = state.uri.queryParameters['name'] ?? '';
        final id = state.uri.queryParameters['id'] ?? '';
        return PasswordInputScreen(userType: userType, name: name, id: id);
      },
    ),
    // 회원가입 화면
    GoRoute(path: '/signup', builder: (context, state) => const SignupScreen()),
    // 일반 사용자 메인 네비게이션
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return MainNavigationShell(navigationShell: navigationShell);
      },
      branches: [
        // 일기 탭
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/main',
              builder: (context, state) => const MainScreen(),
            ),
          ],
        ),
        // 요약 탭
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/summary',
              builder: (context, state) => const SummaryScreen(),
            ),
          ],
        ),
        // 설정 탭
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/setting',
              builder: (context, state) => const SupporterSettingScreen(),
            ),
          ],
        ),
      ],
    ),
    // 보호자 메인 네비게이션
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return SupporterNavigationShell(navigationShell: navigationShell);
      },
      branches: [
        // 홈 탭
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/supporter',
              builder: (context, state) => const SupporterMainScreen(),
            ),
          ],
        ),
        // 분석 탭
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/supporter-analysis',
              builder: (context, state) => const SupporterAnalysisScreen(),
            ),
          ],
        ),
        // 일력 탭
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/supporter-calendar',
              builder: (context, state) => const SupporterCalendarScreen(),
            ),
          ],
        ),
        // 설정 탭
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/supporter-setting',
              builder: (context, state) => const SupporterSettingScreen(),
            ),
          ],
        ),
      ],
    ),
    // 개별 화면들 (하단 네비게이션 없이)
    GoRoute(path: '/record', builder: (context, state) => const RecordScreen()),
    GoRoute(
      path: '/record-test',
      builder: (context, state) {
        final audioIdStr = state.uri.queryParameters['audioId'];
        final audioId = audioIdStr != null ? int.tryParse(audioIdStr) : null;
        return RecordTestView(audioId: audioId);
      },
    ),
    GoRoute(
      path: '/record-fix',
      builder: (context, state) {
        final audioIdStr = state.uri.queryParameters['audioId'];
        final audioId = audioIdStr != null ? int.tryParse(audioIdStr) : null;
        return RecordFixScreen(audioId: audioId);
      },
    ),
    GoRoute(
      path: '/record-final',
      builder: (context, state) {
        final audioIdStr = state.uri.queryParameters['audioId'];
        final audioId = audioIdStr != null ? int.tryParse(audioIdStr) : null;
        return RecordFinalScreen(audioId: audioId);
      },
    ),
    GoRoute(
      path: '/repeat',
      builder: (context, state) {
        final audioIdStr = state.uri.queryParameters['audioId'];
        final audioId = audioIdStr != null ? int.tryParse(audioIdStr) : null;
        return RepeatFlowScreen(audioId: audioId);
      },
    ),
    GoRoute(
      path: '/record-real-final',
      builder: (context, state) => const RecordRealFinalScreen(),
    ),
    GoRoute(
      path: '/full-calendar',
      builder: (context, state) => const FullCalendarScreen(),
    ),
    // 동행자 관리 화면
    GoRoute(
      path: '/companion-management',
      builder: (context, state) => const CompanionManagementScreen(),
    ),
    // 동행자 검색 화면
    GoRoute(
      path: '/companion-search',
      builder: (context, state) => const CompanionSearchScreen(),
    ),
    // 알림 화면
    GoRoute(
      path: '/notifications',
      builder: (context, state) => const NotificationScreen(),
    ),
  ],
);
