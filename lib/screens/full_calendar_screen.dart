import 'package:flutter/material.dart';
import 'package:mental_care/constants/app_colors.dart';
import 'package:mental_care/services/auth_service.dart';

// 별도의 CalendarPage 위젯
class FullCalendarPage extends StatelessWidget {
  final DateTime month;
  final DateTime selectedDate;
  final Map<DateTime, String> recordingDates;
  final Function(DateTime) onDateSelected;

  const FullCalendarPage({
    super.key,
    required this.month,
    required this.selectedDate,
    required this.recordingDates,
    required this.onDateSelected,
  });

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
      final isFuture = date.isAfter(DateTime.now());

      days.add(
        GestureDetector(
          onTap: () => onDateSelected(date),
          child: Container(
            margin: const EdgeInsets.all(1),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.calmBlue0 : null,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  day.toString(),
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                if (hasRecording && !isFuture)
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: recordingColor == 'blue'
                          ? AppColors.primary
                          : recordingColor == 'green'
                          ? Colors.green
                          : recordingColor == 'both'
                          ? Colors.purple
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

class FullCalendarScreen extends StatefulWidget {
  const FullCalendarScreen({super.key});

  @override
  State<FullCalendarScreen> createState() => _FullCalendarScreenState();
}

class _FullCalendarScreenState extends State<FullCalendarScreen> {
  DateTime selectedDate = DateTime.now();
  late PageController _pageController;
  late DateTime _currentMonth;

  // 초기 월을 가운데로 설정하기 위한 상수
  static const int _initialPage = 1000;

  // API 데이터 관련
  Map<DateTime, String> recordingDates = {};
  bool isLoading = true;
  String? errorMessage;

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
      print('[DEBUG] Full Calendar - API 응답 데이터: $calendarData');

      setState(() {
        // 날짜 데이터를 DateTime Map으로 변환
        recordingDates.clear();

        // recordingDates에서 일기 기록 데이터 처리 (파란색)
        final recordingList = calendarData['recordingDates'] as List? ?? [];
        for (String dateStr in recordingList) {
          try {
            final date = DateTime.parse(dateStr);
            final dateKey = DateTime(date.year, date.month, date.day);
            recordingDates[dateKey] = 'blue';
            print('[DEBUG] Full Calendar - 일기 날짜 추가: $dateKey -> blue');
          } catch (e) {
            print('[DEBUG] 날짜 파싱 오류: $dateStr, $e');
          }
        }

        // speechDates가 있다면 따라말하기 데이터도 처리 (초록색)
        final speechList = calendarData['speechDates'] as List? ?? [];
        for (String dateStr in speechList) {
          try {
            final date = DateTime.parse(dateStr);
            final dateKey = DateTime(date.year, date.month, date.day);
            // 이미 일기 기록이 있어도 총 개수만 관리하므로 덮어쓰지 않음
            if (!recordingDates.containsKey(dateKey)) {
              recordingDates[dateKey] = 'green';
            }
          } catch (e) {
            print('[DEBUG] 따라말하기 날짜 파싱 오류: $dateStr, $e');
          }
        }

        isLoading = false;
      });

      print('[DEBUG] Full Calendar - 로드 완료: 총 ${recordingDates.length}개 기록');
      print('[DEBUG] Full Calendar - 최종 recordingDates: $recordingDates');
    } catch (e) {
      print('[DEBUG] Full Calendar - 데이터 로드 실패: $e');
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

  void _showMonthYearPicker(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return _MonthYearPickerDialog(
          selectedDate: _currentMonth,
          onDateSelected: (selectedDate) {
            setState(() {
              _currentMonth = selectedDate;
            });
            // PageController를 선택된 월로 이동
            final now = DateTime.now();
            final monthsFromCurrent =
                (selectedDate.year - now.year) * 12 +
                (selectedDate.month - now.month);
            final targetPage = _initialPage + monthsFromCurrent.round();
            _pageController.animateToPage(
              targetPage,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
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
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios,
            size: 20,
            color: AppColors.coolNeutral10,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          '달력',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.coolNeutral10,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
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
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('다시 시도'),
                    ),
                  ],
                ),
              )
            : Column(
                children: [
                  const SizedBox(height: 24),
                  // 월 네비게이션
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 24),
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
                          onTap: () => _showMonthYearPicker(context),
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
                  // 범례
                  _buildLegend(),
                  const SizedBox(height: 16),
                  // 달력
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: PageView.builder(
                        controller: _pageController,
                        onPageChanged: _onPageChanged,
                        scrollDirection: Axis.horizontal,
                        itemBuilder: (context, index) {
                          final monthToShow = _getMonthForPage(index);
                          return FullCalendarPage(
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
                  ),
                ],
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

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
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
      ),
    );
  }
}

class _MonthYearPickerDialog extends StatefulWidget {
  final DateTime selectedDate;
  final Function(DateTime) onDateSelected;

  const _MonthYearPickerDialog({
    required this.selectedDate,
    required this.onDateSelected,
  });

  @override
  State<_MonthYearPickerDialog> createState() => _MonthYearPickerDialogState();
}

class _MonthYearPickerDialogState extends State<_MonthYearPickerDialog> {
  late int selectedYear;
  int? selectedMonth;

  @override
  void initState() {
    super.initState();
    selectedYear = widget.selectedDate.year;
    selectedMonth = widget.selectedDate.month;
  }

  final List<String> monthNames = [
    '1월',
    '2월',
    '3월',
    '4월',
    '5월',
    '6월',
    '7월',
    '8월',
    '9월',
    '10월',
    '11월',
    '12월',
  ];

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 년도 선택 헤더
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () {
                    setState(() {
                      selectedYear--;
                    });
                  },
                  icon: const Icon(Icons.chevron_left),
                ),
                Text(
                  '$selectedYear년',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: AppColors.coolNeutral10,
                  ),
                ),
                IconButton(
                  onPressed: () {
                    setState(() {
                      selectedYear++;
                    });
                  },
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 24),
            // 월 선택 그리드
            GridView.builder(
              shrinkWrap: true,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 2.5,
              ),
              itemCount: 12,
              itemBuilder: (context, index) {
                final month = index + 1;
                final isSelected = selectedMonth == month;
                final isCurrentMonth =
                    selectedYear == DateTime.now().year &&
                    month == DateTime.now().month;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      selectedMonth = month;
                    });
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: isCurrentMonth
                          ? Border.all(color: AppColors.primary, width: 2)
                          : Border.all(color: Colors.grey[300]!, width: 1),
                    ),
                    child: Center(
                      child: Text(
                        monthNames[index],
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: isSelected
                              ? Colors.white
                              : isCurrentMonth
                              ? AppColors.primary
                              : AppColors.coolNeutral10,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            // 버튼들
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      '취소',
                      style: TextStyle(color: Colors.grey[600], fontSize: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: selectedMonth != null
                        ? () {
                            final newDate = DateTime(
                              selectedYear,
                              selectedMonth!,
                            );
                            widget.onDateSelected(newDate);
                            Navigator.of(context).pop();
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('선택', style: TextStyle(fontSize: 16)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
