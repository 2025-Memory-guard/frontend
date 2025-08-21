import 'package:flutter/material.dart';
import 'package:mental_care/constants/app_colors.dart';
import 'package:mental_care/services/auth_service.dart';

// 별도의 CalendarPage 위젯
class CalendarPage extends StatelessWidget {
  final DateTime month;
  final DateTime selectedDate;
  final Map<DateTime, String> recordingDates;
  final Function(DateTime) onDateSelected;

  const CalendarPage({
    Key? key,
    required this.month,
    required this.selectedDate,
    required this.recordingDates,
    required this.onDateSelected,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final firstDayOfMonth = DateTime(month.year, month.month, 1);
    final lastDayOfMonth = DateTime(month.year, month.month + 1, 0);
    final firstWeekday = firstDayOfMonth.weekday;
    final daysInMonth = lastDayOfMonth.day;

    final days = <Widget>[];

    // 요일 헤더
    final weekDays = ['월', '화', '수', '목', '금', '토', '일'];
    for (final day in weekDays) {
      days.add(
        Container(
          height: 40,
          alignment: Alignment.center,
          child: Text(
            day,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
        ),
      );
    }

    // 이전 달의 빈 칸
    for (int i = 1; i < firstWeekday; i++) {
      days.add(Container());
    }

    // 현재 달의 날짜들
    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(month.year, month.month, day);
      final hasRecording = recordingDates.containsKey(date);
      final recordingColor = recordingDates[date];
      final isSelected =
          selectedDate.year == date.year &&
          selectedDate.month == date.month &&
          selectedDate.day == date.day;

      days.add(
        GestureDetector(
          onTap: () => onDateSelected(date),
          child: Container(
            margin: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.calmBlue1 : null,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  day.toString(),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: isSelected ? AppColors.primary : Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                if (hasRecording)
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: recordingColor == 'blue'
                          ? AppColors.primary
                          : recordingColor == 'green'
                          ? Colors.green
                          : recordingColor == 'both'
                          ? Colors
                                .purple // 둘 다 있는 경우 보라색
                          : Colors.grey,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      recordingColor == 'both' ? Icons.star : Icons.check,
                      size: 10,
                      color: Colors.white,
                    ),
                  )
                else
                  const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      );
    }

    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 0.85, // 높이를 더 크게 설정 (기본값 1.0보다 작으면 높이가 커짐)
      children: days,
    );
  }
}

class SupporterCalendarScreen extends StatefulWidget {
  const SupporterCalendarScreen({super.key});

  @override
  State<SupporterCalendarScreen> createState() =>
      _SupporterCalendarScreenState();
}

class _SupporterCalendarScreenState extends State<SupporterCalendarScreen> {
  DateTime selectedDate = DateTime.now();
  late PageController _pageController;
  late DateTime _currentMonth;

  // 초기 월을 가운데로 설정하기 위한 상수
  static const int _initialPage = 1000;

  // API 데이터 관련
  Map<DateTime, String> recordingDates = {};
  bool isLoading = true;
  String? errorMessage;
  List<String> recordingDateStrings = [];
  List<String> speechDateStrings = [];

  @override
  void initState() {
    super.initState();
    _currentMonth = DateTime.now();
    _pageController = PageController(initialPage: _initialPage);
    _loadCalendarData();
  }

  Future<void> _loadCalendarData() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      final calendarData = await AuthService.getSupporterCalendarData();
      print('[DEBUG] 달력 화면 - API 응답 데이터: $calendarData');

      setState(() {
        recordingDateStrings = List<String>.from(
          calendarData['recordingDates'] ?? [],
        );
        speechDateStrings = List<String>.from(
          calendarData['speechDates'] ?? [],
        );

        // 문자열 날짜를 DateTime으로 변환하고 색상 매핑
        recordingDates.clear();

        // 모든 활동 날짜를 통합 관리
        Set<DateTime> allActivityDates = {};

        // 음성일기 기록
        for (String dateStr in recordingDateStrings) {
          try {
            final date = DateTime.parse(dateStr);
            final dateKey = DateTime(date.year, date.month, date.day);
            allActivityDates.add(dateKey);
            recordingDates[dateKey] = 'blue';
            print('[DEBUG] 일기 날짜 추가: $dateKey -> blue');
          } catch (e) {
            print('[DEBUG] 음성일기 날짜 파싱 오류: $dateStr, $e');
          }
        }

        // 따라말하기 기록
        for (String dateStr in speechDateStrings) {
          try {
            final date = DateTime.parse(dateStr);
            final dateKey = DateTime(date.year, date.month, date.day);
            allActivityDates.add(dateKey);
            // 이미 일기 기록이 있어도 총 개수만 관리하므로 덮어쓰지 않음
            if (!recordingDates.containsKey(dateKey)) {
              recordingDates[dateKey] = 'green';
            }
          } catch (e) {
            print('[DEBUG] 따라말하기 날짜 파싱 오료: $dateStr, $e');
          }
        }

        isLoading = false;
      });

      print('[DEBUG] 달력 데이터 로드 완료: 일기 ${recordingDateStrings.length}개, 따라말하기 ${speechDateStrings.length}개');
      print('[DEBUG] 최종 recordingDates: $recordingDates');
    } catch (e) {
      print('[DEBUG] 달력 데이터 로드 실패: $e');
      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  DateTime _getMonthForPage(int page) {
    final monthsFromCurrent = page - _initialPage;
    final now = DateTime.now();
    return DateTime(now.year, now.month + monthsFromCurrent);
  }

  void _onPageChanged(int page) {
    setState(() {
      _currentMonth = _getMonthForPage(page);
    });
  }

  void _showMonthYearPicker() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        DateTime tempDate = _currentMonth;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('날짜 선택'),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 년도 선택
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left),
                          onPressed: () {
                            setDialogState(() {
                              tempDate = DateTime(
                                tempDate.year - 1,
                                tempDate.month,
                              );
                            });
                          },
                        ),
                        Text(
                          '${tempDate.year}년',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right),
                          onPressed: () {
                            setDialogState(() {
                              tempDate = DateTime(
                                tempDate.year + 1,
                                tempDate.month,
                              );
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // 월 선택 그리드
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            childAspectRatio: 2,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                          ),
                      itemCount: 12,
                      itemBuilder: (context, index) {
                        final month = index + 1;
                        final isSelected = tempDate.month == month;
                        return InkWell(
                          onTap: () {
                            setDialogState(() {
                              tempDate = DateTime(tempDate.year, month);
                            });
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primary
                                  : Colors.grey[100],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${month}월',
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : Colors.black87,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: const Text('취소'),
                ),
                TextButton(
                  onPressed: () {
                    // 선택한 날짜로 페이지 이동
                    final now = DateTime.now();
                    final monthDiff =
                        (tempDate.year - now.year) * 12 +
                        (tempDate.month - now.month);
                    final targetPage = _initialPage + monthDiff;
                    _pageController.jumpToPage(targetPage);
                    Navigator.of(context).pop();
                  },
                  child: const Text('확인'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: isLoading
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: AppColors.primary),
                      SizedBox(height: 16),
                      Text(
                        '달력 데이터를 불러오고 있어요...',
                        style: TextStyle(fontSize: 16, color: Colors.grey),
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
                        onPressed: _loadCalendarData,
                        child: const Text('다시 시도'),
                      ),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    Container(
                      alignment: Alignment.center,
                      child: const Text(
                        '달력',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: AppColors.coolNeutral10,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    // 월 네비게이션 - fullCalendarView 스타일
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.coolNeutral1,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          GestureDetector(
                            onTap: _showMonthYearPicker,
                            child: Row(
                              children: [
                                Image.asset("lib/assets/calendarIcon.png"),
                                const SizedBox(width: 8),
                                Text(
                                  '${_currentMonth.year}년 ${_currentMonth.month}월',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.coolNeutral10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              GestureDetector(
                                onTap: () {
                                  _pageController.previousPage(
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeInOut,
                                  );
                                },
                                child: const Icon(
                                  Icons.chevron_left,
                                  size: 24,
                                  color: AppColors.coolNeutral7,
                                ),
                              ),
                              const SizedBox(width: 16),
                              GestureDetector(
                                onTap: () {
                                  _pageController.nextPage(
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeInOut,
                                  );
                                },
                                child: const Icon(
                                  Icons.chevron_right,
                                  size: 24,
                                  color: AppColors.coolNeutral7,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    // 범례 (달력 위)
                    _buildLegend(),
                    const SizedBox(height: 16),
                    // 달력 위젯 - PageView로 구현
                    Expanded(
                      child: PageView.builder(
                        controller: _pageController,
                        onPageChanged: _onPageChanged,
                        scrollDirection: Axis.horizontal, // 가로 스크롤
                        itemBuilder: (context, index) {
                          final monthToShow = _getMonthForPage(index);
                          return CalendarPage(
                            month: monthToShow,
                            selectedDate: selectedDate,
                            recordingDates: recordingDates,
                            onDateSelected: (date) {
                              setState(() {
                                selectedDate = date;
                              });
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildLegend() {
    // 해당 월의 전체 활동 날짜 개수 계산
    int totalCount = recordingDates.keys.where((date) {
      return date.year == _currentMonth.year &&
          date.month == _currentMonth.month;
    }).length;

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.coolNeutral3,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            '총 ${totalCount}개',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.coolNeutral7,
            ),
          ),
        ),
      ],
    );
  }
}
