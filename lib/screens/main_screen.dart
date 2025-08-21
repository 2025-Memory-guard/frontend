import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:mental_care/constants/app_colors.dart';
import 'package:mental_care/widgets/custom_modal.dart';
import 'package:mental_care/services/auth_service.dart';
import 'package:mental_care/models/home_data.dart';
import 'package:mental_care/services/token_manager.dart';
import 'package:mental_care/providers/notification_provider.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  DateTime selectedDate = DateTime.now();
  DateTime currentWeekStart = DateTime.now().subtract(
    Duration(days: DateTime.now().weekday - 1),
  );
  int currentIndex = 0;

  // API 데이터
  HomeData? homeData;
  List<DiaryItem> selectedDateDiaries = [];
  bool isLoading = true;
  bool isDiariesLoading = false;
  String? errorMessage;
  String? username;

  // 기록이 있는 날짜들 (API에서 받아온 데이터로 업데이트됨)
  Set<DateTime> recordedDates = {};

  // 동반자용 녹음 날짜 데이터
  final Map<DateTime, String> fullRecordingDates = {
    DateTime(2025, 7, 1): 'blue',
    DateTime(2025, 7, 2): 'blue',
    DateTime(2025, 7, 3): 'green',
    DateTime(2025, 7, 5): 'green',
    DateTime(2025, 7, 6): 'green',
    DateTime(2025, 7, 8): 'green',
    DateTime(2025, 7, 9): 'blue',
    DateTime(2025, 7, 10): 'blue',
    DateTime(2025, 7, 11): 'blue',
    DateTime(2025, 7, 12): 'green',
    DateTime(2025, 7, 13): 'green',
    DateTime(2025, 7, 15): 'green',
    DateTime(2025, 7, 16): 'blue',
    DateTime(2025, 7, 18): 'blue',
    DateTime(2025, 7, 19): 'green',
    DateTime(2025, 7, 20): 'green',
    DateTime(2025, 7, 21): 'blue',
    DateTime(2025, 7, 22): 'green',
    DateTime(2025, 7, 23): 'blue',
    DateTime(2025, 7, 24): 'blue',
    DateTime(2025, 7, 25): 'blue',
  };

  List<Map<String, dynamic>> getWeekDays() {
    List<Map<String, dynamic>> weekDays = [];

    for (int i = 0; i < 7; i++) {
      DateTime day = currentWeekStart.add(Duration(days: i));
      weekDays.add({
        'weekday': _getWeekdayName(day.weekday),
        'day': day.day,
        'isRecorded': recordedDates.any(
          (date) =>
              date.year == day.year &&
              date.month == day.month &&
              date.day == day.day,
        ),
        'date': day,
        'isToday': _isToday(day),
        'isSelected': _isSameDay(day, selectedDate),
        'isFuture': day.isAfter(DateTime.now()),
      });
    }
    return weekDays;
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
        date1.month == date2.month &&
        date1.day == date2.day;
  }

  String _getWeekNumber() {
    // 해당 월의 첫 날
    DateTime firstDayOfMonth = DateTime(
      selectedDate.year,
      selectedDate.month,
      1,
    );

    // 해당 월의 첫 번째 월요일 찾기
    DateTime firstMonday = firstDayOfMonth;
    while (firstMonday.weekday != DateTime.monday) {
      firstMonday = firstMonday.add(const Duration(days: 1));
    }

    // 현재 날짜가 첫 번째 월요일 이전이면 1주차
    if (selectedDate.isBefore(firstMonday)) {
      return '1주차';
    }

    // 첫 번째 월요일로부터 몇 주차인지 계산
    int daysDifference = selectedDate.difference(firstMonday).inDays;
    int weekOfMonth = (daysDifference ~/ 7) + 1;
    return '$weekOfMonth주차';
  }

  void _goToPreviousWeek() {
    setState(() {
      currentWeekStart = currentWeekStart.subtract(const Duration(days: 7));
      selectedDate = currentWeekStart;
    });
  }

  void _goToNextWeek() {
    setState(() {
      currentWeekStart = currentWeekStart.add(const Duration(days: 7));
      selectedDate = currentWeekStart;
    });
  }

  void _selectDate(DateTime date) {
    setState(() {
      selectedDate = date;
    });
    _loadSelectedDateDiaries();
  }

  Future<void> _loadSelectedDateDiaries() async {
    try {
      setState(() {
        isDiariesLoading = true;
      });

      final diaries = await AuthService.getWardDiariesByDate(selectedDate);

      setState(() {
        selectedDateDiaries = diaries;
        isDiariesLoading = false;
      });
    } catch (e) {
      setState(() {
        selectedDateDiaries = [];
        isDiariesLoading = false;
      });
    }
  }

  // 선택된 날짜의 일기 반환
  List<DiaryItem> _getSelectedDateDiaries() {
    return selectedDateDiaries;
  }

  @override
  void initState() {
    super.initState();
    _loadHomeData();
    _loadUsername();
    _loadSelectedDateDiaries();
    // 알림 데이터 로드
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().loadNotifications(refresh: true);
    });
  }

  Future<void> _loadUsername() async {
    try {
      final userInfo = await TokenManager.getUserInfo();

      // userType이 null인 경우 기본값 설정 (피보호자로 가정)
      if (userInfo['userType'] == null) {
        await TokenManager.updateUserInfo(
          userType: 'ROLE_USER',
          username: userInfo['userId'] ?? '사용자',
        );
        // userInfo 업데이트 완료
      }

      setState(() {
        username = userInfo['username'] ?? userInfo['userId'] ?? '사용자';
      });
    } catch (e) {
      // 오류 발생 시 기본값 설정
      setState(() {
        username = '사용자';
      });
    }
  }

  Future<void> _loadHomeData() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      final data = await AuthService.getWardHomeData();

      // weeklyStamps를 recordedDates로 변환
      final Set<DateTime> stamps = {};
      for (String dateStr in data.weeklyStamps) {
        try {
          stamps.add(DateTime.parse(dateStr));
        } catch (e) {
          // 날짜 파싱 실패 시 무시
        }
      }

      setState(() {
        homeData = data;
        recordedDates = stamps;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  String _getWeekdayName(int weekday) {
    switch (weekday) {
      case 1:
        return '월';
      case 2:
        return '화';
      case 3:
        return '수';
      case 4:
        return '목';
      case 5:
        return '금';
      case 6:
        return '토';
      case 7:
        return '일';
      default:
        return '';
    }
  }

  void _showRecordModal() {
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: CustomModal(
          title: '녹음을 시작하시겠습니까?',
          subtitle: '시작하기 버튼을 누르면 녹음이 시작돼요',
          leftButtonText: '취소하기',
          rightButtonText: '시작하기',
          onLeftButtonPressed: () {
            Navigator.pop(context);
          },
          onRightButtonPressed: () {
            Navigator.pop(context);
            context.push('/record');
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.neutral,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 20,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '소리동행',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Consumer<NotificationProvider>(
                      builder: (context, provider, _) {
                        final hasUnread = provider.unreadCount > 0;
                        return GestureDetector(
                          onTap: () {
                            context.push('/notifications');
                          },
                          child: Stack(
                            children: [
                              Image.asset(
                                hasUnread 
                                    ? 'lib/assets/letterExistIcon.png'
                                    : 'lib/assets/alertOff.png',
                                width: 24,
                                height: 24,
                              ),
                              if (hasUnread && provider.unreadCount > 0)
                                Positioned(
                                  right: 0,
                                  top: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: BoxDecoration(
                                      color: AppColors.error,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    constraints: const BoxConstraints(
                                      minWidth: 14,
                                      minHeight: 14,
                                    ),
                                    child: Text(
                                      provider.unreadCount > 99 
                                          ? '99+' 
                                          : provider.unreadCount.toString(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 8,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    Text(
                      '${username ?? '사용자'}님,',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
                      ),
                    ),
                    const Text(
                      '오늘 하루는 어떠셨나요?',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (homeData != null &&
                        homeData!.consecutiveRecordingDays > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.local_fire_department,
                              color: AppColors.primary,
                              size: 24,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${homeData!.consecutiveRecordingDays}일 연속 기록 중!',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    '${selectedDate.year}',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.grey[700],
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                ],
                              ),

                              TextButton(
                                onPressed: () {
                                  context.push('/full-calendar');
                                },
                                child: Row(
                                  children: [
                                    Text(
                                      '전체보기',
                                      style: TextStyle(
                                        color: Colors.black,
                                        fontSize: 15,
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right,
                                      size: 20,
                                      color: Colors.black,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Image.asset("lib/assets/calendarIcon.png"),
                              Text(
                                '${selectedDate.month}월 ${_getWeekNumber()}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  color: Colors.black,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: getWeekDays().map((day) {
                              return GestureDetector(
                                onTap: () => _selectDate(day['date']),
                                child: day['isSelected']
                                    ? Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary.withValues(
                                            alpha: 0.1,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Column(
                                          children: [
                                            Text(
                                              day['weekday'],
                                              style: TextStyle(
                                                fontSize: 16,
                                                color: AppColors.primary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Container(
                                              width: 36,
                                              height: 36,
                                              decoration: BoxDecoration(
                                                color: Colors.transparent,
                                                borderRadius:
                                                    BorderRadius.circular(18),
                                              ),
                                              child: Center(
                                                child: Text(
                                                  '${day['day']}',
                                                  style: TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w600,
                                                    color: AppColors.primary,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            if (!day['isFuture'] &&
                                                day['isRecorded'])
                                              Icon(
                                                Icons.check_circle,
                                                size: 20,
                                                color: AppColors.primary,
                                              )
                                            else if (!day['isFuture'] &&
                                                !day['isToday'] &&
                                                !day['isRecorded'])
                                              Icon(
                                                Icons.check_circle,
                                                size: 20,
                                                color: Colors.grey[300],
                                              )
                                            else
                                              const SizedBox(height: 20),
                                          ],
                                        ),
                                      )
                                    : Column(
                                        children: [
                                          Text(
                                            day['weekday'],
                                            style: TextStyle(
                                              fontSize: 16,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Container(
                                            width: 36,
                                            height: 36,
                                            decoration: BoxDecoration(
                                              color: Colors.transparent,
                                              borderRadius:
                                                  BorderRadius.circular(18),
                                            ),
                                            child: Center(
                                              child: Text(
                                                '${day['day']}',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w400,
                                                  color: Colors.black,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          if (!day['isFuture'] &&
                                              day['isRecorded'])
                                            Icon(
                                              Icons.check_circle,
                                              size: 20,
                                              color: AppColors.primary,
                                            )
                                          else if (!day['isFuture'] &&
                                              !day['isToday'] &&
                                              !day['isRecorded'])
                                            Icon(
                                              Icons.check_circle,
                                              size: 20,
                                              color: Colors.grey[300],
                                            )
                                          else
                                            const SizedBox(height: 20),
                                        ],
                                      ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          onPressed: _goToPreviousWeek,
                          icon: Image.asset("lib/assets/leftArrowIcon.png"),
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 16),
                        Text(
                          '${selectedDate.month}월 ${selectedDate.day}일 (${_getWeekdayName(selectedDate.weekday)})',
                          style: const TextStyle(
                            fontSize: 18,
                            color: Colors.black,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        IconButton(
                          onPressed: _goToNextWeek,
                          icon: Image.asset("lib/assets/rightArrowIcon.png"),
                          color: Colors.grey[600],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (isLoading)
                      const Center(child: CircularProgressIndicator())
                    else if (errorMessage != null)
                      Center(
                        child: Column(
                          children: [
                            Text(
                              '데이터를 불러올 수 없습니다',
                              style: TextStyle(color: Colors.red[600]),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(8),
                              margin: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                errorMessage ?? '알 수 없는 오류',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[700],
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: _loadHomeData,
                              child: const Text('다시 시도'),
                            ),
                          ],
                        ),
                      )
                    else if (isDiariesLoading)
                      const Center(child: CircularProgressIndicator())
                    else if (_getSelectedDateDiaries().isNotEmpty)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${selectedDate.month}월 ${selectedDate.day}일의 일기',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Colors.black,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ..._getSelectedDateDiaries().map(
                            (diary) => GestureDetector(
                              onTap: () {
                                // 해당 일기의 audioId로 record-test 페이지로 이동
                                context.go(
                                  '/record-test?audioId=${diary.audioId}',
                                );
                              },
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.05,
                                      ),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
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
                                        Icons.play_arrow,
                                        color: AppColors.primary,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            diary.title,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${diary.duration ~/ 60}분 ${diary.duration % 60}초',
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right,
                                      color: Colors.grey[400],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      Center(
                        child: Text(
                          '${selectedDate.month}월 ${selectedDate.day}일의 일기가 없습니다.\n일기 녹음을 시작해볼까요?',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    const SizedBox(height: 32),
                    Center(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: TextButton.icon(
                          onPressed: _showRecordModal,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                          ),
                          icon: const Icon(Icons.add, size: 20),
                          label: const Text(
                            '새 일기 추가하기',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                    // 스크롤 테스트를 위한 추가 여백
                    const SizedBox(height: 100),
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
