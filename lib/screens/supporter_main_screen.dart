import 'package:flutter/material.dart';
import 'package:mental_care/constants/app_colors.dart';
import 'package:mental_care/services/auth_service.dart';

class SupporterMainScreen extends StatefulWidget {
  const SupporterMainScreen({super.key});

  @override
  State<SupporterMainScreen> createState() => _SupporterMainScreenState();
}

class _SupporterMainScreenState extends State<SupporterMainScreen> {
  DateTime selectedDate = DateTime.now();
  late DateTime currentWeekStart;

  // API 데이터
  bool isLoading = true;
  String? errorMessage;
  String selectedWardName = '사용자';
  String selectedWardUserId = '';
  int consecutiveRecordingDays = 0;
  Set<DateTime> recordedDates = {};
  List<Map<String, dynamic>> diaryEntries = [];

  @override
  void initState() {
    super.initState();
    // 현재 주의 월요일로 초기화
    final now = DateTime.now();
    currentWeekStart = now.subtract(Duration(days: now.weekday - 1));
    _loadHomeData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 화면으로 돌아왔을 때 데이터 새로고침
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadHomeData();
      }
    });
  }

  Future<void> _loadHomeData() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      final data = await AuthService.getSupporterHomeData();
      
      // 설정 데이터에서 현재 선택된 피보호자 정보 가져오기
      final settingData = await AuthService.getSupporterSettingData();
      final primaryWard = settingData['primaryWardUserDto'];

      print('[DEBUG] ========== SUPPORTER MAIN SCREEN DEBUG ==========');
      print('[DEBUG] 홈 데이터: $data');
      print('[DEBUG] 홈 데이터 wardUsername: ${data['wardUsername']}');
      print('[DEBUG] 홈 데이터 weeklyStamps: ${data['weeklyStamps']}');
      print('[DEBUG] 설정 데이터: $settingData');
      print('[DEBUG] primaryWard: $primaryWard');
      print('[DEBUG] primaryWard name: ${primaryWard?['name']}');
      print('[DEBUG] primaryWard userId: ${primaryWard?['userId']}');
      print('[DEBUG] primaryWard primary: ${primaryWard?['primary']}');
      
      // 홈 데이터와 설정 데이터의 일치 여부 확인
      final homeWardUserId = data['wardUsername'];
      final settingWardUserId = primaryWard?['userId'];
      print('[DEBUG] 홈 wardUsername: $homeWardUserId vs 설정 primaryWard userId: $settingWardUserId');
      print('[DEBUG] 일치 여부: ${homeWardUserId == settingWardUserId}');
      print('[DEBUG] ================================================');

      setState(() {
        // 홈 데이터의 wardUsername을 우선 사용 (서버에서 이미 올바른 primary 피보호자 ID를 반환)
        selectedWardUserId = data['wardUsername'] ?? '';
        
        // 이름은 primaryWard에서 가져오되, userId가 일치하는지 확인
        if (homeWardUserId == settingWardUserId && primaryWard?['name'] != null) {
          selectedWardName = primaryWard['name'];
        } else {
          // 일치하지 않으면 userId를 이름으로 사용 (임시)
          selectedWardName = homeWardUserId ?? '사용자';
        }
        consecutiveRecordingDays = data['consecutiveRecordingDays'] ?? 0;

        // weeklyStamps를 DateTime Set으로 변환
        recordedDates = (data['weeklyStamps'] as List? ?? [])
            .map((dateStr) => DateTime.parse(dateStr))
            .toSet();
        
        print('[DEBUG] 변환된 recordedDates: $recordedDates');

        // diarys를 변환
        diaryEntries = (data['diarys'] as List? ?? [])
            .map(
              (diary) => {
                'title': diary['title'],
                'date': DateTime.parse(diary['createdAt']),
                'hasAudio': true,
              },
            )
            .toList();

        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  List<Map<String, dynamic>> getWeekDays() {
    List<Map<String, dynamic>> weekDays = [];
    final today = DateTime.now();
    
    print('[DEBUG] getWeekDays - recordedDates: $recordedDates');
    print('[DEBUG] getWeekDays - currentWeekStart: $currentWeekStart');

    for (int i = 0; i < 7; i++) {
      DateTime day = currentWeekStart.add(Duration(days: i));
      bool isActuallyRecorded = recordedDates.any(
        (date) =>
            date.year == day.year &&
            date.month == day.month &&
            date.day == day.day,
      );
      
      if (isActuallyRecorded) {
        print('[DEBUG] getWeekDays - ${day.year}-${day.month}-${day.day}는 기록됨');
      }
      
      // 내일 이후 날짜인지 확인 (오늘은 포함하지 않음)
      final tomorrow = DateTime(today.year, today.month, today.day).add(Duration(days: 1));
      bool isAfterToday = day.isAfter(tomorrow) || day.isAtSameMomentAs(tomorrow);
      
      weekDays.add({
        'weekday': _getWeekdayName(day.weekday),
        'day': day.day,
        'isRecorded': isActuallyRecorded, // 오늘도 체크 표시 허용
        'date': day,
        'isToday': _isToday(day),
        'isSelected': _isSameDay(day, selectedDate),
        'isAfterToday': isAfterToday, // 미래 날짜 플래그 추가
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
  }

  int _getWeekOfMonth() {
    final firstDayOfMonth = DateTime(
      currentWeekStart.year,
      currentWeekStart.month,
      1,
    );
    final weekNumber =
        ((currentWeekStart.day + firstDayOfMonth.weekday - 2) / 7).ceil();
    return weekNumber;
  }

  Future<void> _showPokeDialog() async {
    print('[DEBUG] 찌르기 다이얼로그 열기 - selectedWardUserId: $selectedWardUserId');
    
    if (selectedWardUserId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('피보호자 정보가 없습니다. 설정에서 피보호자를 선택해주세요.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final TextEditingController messageController = TextEditingController();

    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.notifications_outlined,
                  color: AppColors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '$selectedWardName님에게 찌르기',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '응원 메시지를 입력해주세요',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: messageController,
                decoration: InputDecoration(
                  hintText: '오늘 녹음 어때요? 힘내세요!',
                  hintStyle: TextStyle(
                    color: Colors.grey[400],
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppColors.primary, width: 2),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                  contentPadding: const EdgeInsets.all(16),
                ),
                maxLines: 3,
                maxLength: 100,
                style: const TextStyle(fontSize: 16),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              child: Text(
                '취소',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: () async {
                  final message = messageController.text.trim();
                  if (message.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('메시지를 입력해주세요.'),
                        backgroundColor: Colors.orange,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    );
                    return;
                  }

                  Navigator.of(context).pop();
                  await _sendPoke(message);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  '보내기',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
          actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        );
      },
    );
  }

  Future<void> _sendPoke(String message) async {
    try {
      // 로딩 다이얼로그 표시
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            content: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  color: AppColors.primary,
                  strokeWidth: 3,
                ),
                const SizedBox(width: 20),
                const Text(
                  '찌르기를 보내는 중...',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            contentPadding: const EdgeInsets.all(24),
          );
        },
      );

      final result = await AuthService.pokeWard(selectedWardUserId, message);

      // 로딩 다이얼로그 닫기 - Navigator.canPop() 체크 추가
      if (context.mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }

      // 성공 메시지 표시
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  Icons.check_circle,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    result.isNotEmpty ? result : '찌르기를 보냈습니다!',
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    } catch (e) {
      // 로딩 다이얼로그 닫기 - Navigator.canPop() 체크 추가
      if (context.mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }

      // 에러 메시지 표시
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  Icons.error_outline,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '찌르기 전송에 실패했습니다: $e',
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.red[600],
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                // 헤더
                Row(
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
                    Image.asset(
                      'lib/assets/alertOff.png',
                      width: 24,
                      height: 24,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // 히어로 섹션 (파란색 카드)
                if (isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (errorMessage != null)
                  Center(
                    child: Column(
                      children: [
                        Text(
                          '데이터를 불러올 수 없습니다',
                          style: TextStyle(color: Colors.red),
                        ),
                        TextButton(
                          onPressed: _loadHomeData,
                          child: Text('다시 시도'),
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primary,
                          AppColors.primary.withValues(alpha: 0.8),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.3),
                          blurRadius: 15,
                          offset: const Offset(0, 8),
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
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.favorite,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$selectedWardName 보호자님,',
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const Text(
                                    '복습진행 동행하기',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '$consecutiveRecordingDays일 연속 잘 해보고 계세요! 🎉',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 32),
                // 달력 섹션
                if (!isLoading && errorMessage == null)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 20,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.calendar_today,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '${currentWeekStart.year}년 ${currentWeekStart.month}월 ${_getWeekOfMonth()}주차',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                IconButton(
                                  icon: Icon(Icons.chevron_left, color: AppColors.primary),
                                  onPressed: _goToPreviousWeek,
                                ),
                                IconButton(
                                  icon: Icon(Icons.chevron_right, color: AppColors.primary),
                                  onPressed: _goToNextWeek,
                                ),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: getWeekDays().map((day) {
                            return GestureDetector(
                              onTap: () => _selectDate(day['date']),
                              child: Column(
                                children: [
                                  Text(
                                    day['weekday'],
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: day['isSelected']
                                          ? AppColors.primary.withValues(
                                              alpha: 0.1,
                                            )
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(18),
                                      border: day['isToday']
                                          ? Border.all(
                                              color: AppColors.primary,
                                              width: 2,
                                            )
                                          : null,
                                    ),
                                    child: Center(
                                      child: Text(
                                        '${day['day']}',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight:
                                              day['isSelected'] ||
                                                  day['isToday']
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                          color:
                                              day['isSelected'] ||
                                                  day['isToday']
                                              ? AppColors.primary
                                              : Colors.black,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  // 체크 아이콘 표시 (오늘까지만)
                                  if (!day['isAfterToday'])
                                    Icon(
                                      Icons.check_circle,
                                      size: 20,
                                      color: day['isRecorded']
                                          ? AppColors.primary
                                          : Colors.grey[300],
                                    )
                                  else
                                    // 미래 날짜에는 투명한 공간으로 처리 (레이아웃 유지)
                                    const SizedBox(
                                      width: 20,
                                      height: 20,
                                    ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 32),
                // 일기 목록
                if (!isLoading && diaryEntries.isNotEmpty) ...[
                  Row(
                    children: [
                      Container(
                        width: 4,
                        height: 20,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '$selectedWardName님이 오늘 일기를 기록했어요',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  ...diaryEntries.map((entry) => _buildDiaryCard(entry)),
                ],
                const SizedBox(height: 32),
                // 동행자 카드 (맨 아래로 이동)
                if (!isLoading && errorMessage == null)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        width: 1,
                      ),
                    ),
                    child: selectedWardUserId.isEmpty
                        ? Row(
                            children: [
                              Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      AppColors.primary.withValues(alpha: 0.1),
                                      AppColors.primary.withValues(alpha: 0.05),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(
                                  Icons.person_add_outlined,
                                  color: AppColors.primary,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      '피보호자를 선택해주세요',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '설정에서 동행할 피보호자를 선택할 수 있습니다',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey[600],
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              // 아바타
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      AppColors.primary.withValues(alpha: 0.15),
                                      AppColors.primary.withValues(alpha: 0.1),
                                    ],
                                  ),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary.withValues(alpha: 0.2),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  Icons.person,
                                  color: AppColors.primary,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(width: 18),
                              // 정보
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      selectedWardName,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '함께하는 동행자',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey[600],
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // 찌르기 버튼
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(24),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary.withValues(alpha: 0.25),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: ElevatedButton.icon(
                                  onPressed: _showPokeDialog,
                                  icon: const Icon(Icons.notifications_outlined, size: 18),
                                  label: const Text('찌르기'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                    textStyle: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                const SizedBox(height: 80), // 하단 네비게이션 공간
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDiaryCard(Map<String, dynamic> entry) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: Colors.grey.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          // 아이콘 컨테이너
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.edit_note,
              color: AppColors.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry['title'],
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${entry['date'].year}.${entry['date'].month.toString().padLeft(2, '0')}.${entry['date'].day.toString().padLeft(2, '0')}.${_getWeekdayName(entry['date'].weekday)}',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (entry['hasAudio'])
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.tertiary,
                    AppColors.tertiary.withValues(alpha: 0.8),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.tertiary.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.headphones,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '축하하기',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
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