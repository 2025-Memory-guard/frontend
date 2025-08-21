import 'package:flutter/material.dart';
import 'package:mental_care/constants/app_colors.dart';
import 'package:mental_care/services/auth_service.dart';
import 'package:mental_care/models/ward_analysis_report.dart';
import 'package:mental_care/services/token_manager.dart';

class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key});

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  DateTime selectedDate = DateTime.now();
  DateTime currentWeekStart = DateTime.now().subtract(
    Duration(days: DateTime.now().weekday - 1),
  );
  
  WardAnalysisReport? analysisReport;
  bool isLoading = true;
  String? errorMessage;
  String? userName;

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

  @override
  void initState() {
    super.initState();
    _loadAnalysisReport();
  }

  Future<void> _loadAnalysisReport() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      // 먼저 홈 데이터를 가져와서 최신 audioId 획득
      final homeData = await AuthService.getWardHomeData();
      
      // diaryList에서 가장 최신 녹음의 audioId 찾기
      int? latestAudioId;
      if (homeData.diaryList.isNotEmpty) {
        // diaryList는 최신순으로 정렬되어 있다고 가정
        latestAudioId = homeData.diaryList.first.audioId;
      }
      
      if (latestAudioId == null) {
        throw Exception('아직 녹음 기록이 없습니다');
      }

      // audioId를 사용하여 분석 리포트 가져오기
      final reportData = await AuthService.getWardSelfAnalysisReport(latestAudioId);
      final userInfo = await TokenManager.getUserInfo();
      
      setState(() {
        analysisReport = WardAnalysisReport.fromJson(reportData);
        userName = userInfo['username'] ?? '사용자';
        isLoading = false;
      });
    } catch (e) {
      print('[DEBUG] 분석 리포트 로드 실패: $e');
      setState(() {
        isLoading = false;
        // 에러 메시지를 더 사용자 친화적으로 변경
        if (e.toString().contains('400') || e.toString().contains('404') || 
            e.toString().contains('분석 데이터가 없습니다') ||
            e.toString().contains('아직 녹음 기록이 없습니다')) {
          errorMessage = '아직 녹음 기록이 없습니다';
        } else if (e.toString().contains('401') || e.toString().contains('인증')) {
          errorMessage = '로그인이 필요합니다';
        } else if (e.toString().contains('Connection') || e.toString().contains('SocketException')) {
          errorMessage = '인터넷 연결을 확인해주세요';
        } else if (e.toString().contains('서버')) {
          errorMessage = '서버 연결에 실패했습니다';
        } else {
          errorMessage = '데이터를 불러올 수 없습니다';
        }
      });
    }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.neutral,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            backgroundColor: AppColors.neutral,
            elevation: 0,
            pinned: true,
            floating: false,
            snap: false,
            automaticallyImplyLeading: false,
            toolbarHeight: 80,
            title: const Text(
              '분석 리포트',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            centerTitle: true,
            actions: [
              IconButton(
                onPressed: _loadAnalysisReport,
                icon: const Icon(Icons.refresh),
                tooltip: '새로고침',
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: isLoading
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(40),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  : errorMessage != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 60),
                            child: Column(
                              children: [
                                Icon(
                                  errorMessage == '아직 녹음 기록이 없습니다' 
                                      ? Icons.mic_none_outlined
                                      : Icons.error_outline,
                                  size: 64,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  errorMessage!,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.grey[700],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  errorMessage == '아직 녹음 기록이 없습니다'
                                      ? '음성 일기를 녹음하면\n분석 결과를 확인할 수 있어요'
                                      : '잠시 후 다시 시도해주세요',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey[500],
                                    height: 1.5,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 24),
                                if (errorMessage != '아직 녹음 기록이 없습니다')
                                  ElevatedButton.icon(
                                    onPressed: _loadAnalysisReport,
                                    icon: const Icon(Icons.refresh, size: 18),
                                    label: const Text('다시 시도'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24,
                                        vertical: 12,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                  const SizedBox(height: 20),
                // 사용자님의 현재 상황을 알려드려요
                Text(
                  '${userName ?? '사용자'}님의',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                const Text(
                  '현재 상황을 알려드려요',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 32),
                // 월 선택
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: _goToPreviousWeek,
                      icon: Image.asset("lib/assets/leftArrowIcon.png"),
                      color: Colors.grey[600],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),

                      child: Row(
                        children: [
                          Image.asset(
                            "lib/assets/calendarIcon.png",
                            width: 20,
                            height: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${selectedDate.month}월 ${_getWeekNumber()}',
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _goToNextWeek,
                      icon: Image.asset("lib/assets/rightArrowIcon.png"),
                      color: Colors.grey[600],
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // 종합 점수 카드
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '종합 점수 ${analysisReport?.avgScore.toStringAsFixed(1)}점',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          analysisReport?.riskLevel ?? '안정단계',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                // 지표로 보는 나의 말하기 실력은?
                const Text(
                  '지표로 보는 나의 말하기 실력은?',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 20),
                // 첫 번째 행 - 발화량, 평균 무음 길이
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricCard(
                        title: '발화량',
                        iconAsset: 'lib/assets/speakerIcon.png',
                        value: '${analysisReport?.utteranceVolume.toStringAsFixed(0) ?? '0'}',
                        unit: '어절',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildMetricCard(
                        title: '평균 무음 길이',
                        iconAsset: 'lib/assets/timerIcon.png',
                        value: '${analysisReport?.avgSilenceDuration.toStringAsFixed(1) ?? '0.0'}',
                        unit: '초',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // 두 번째 행 - 발화속도, 정확한 어휘 사용률
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricCard(
                        title: '발화속도',
                        iconAsset: 'lib/assets/fastForwardIcon.png',
                        value: '${analysisReport?.speakingRate.toStringAsFixed(0) ?? '0'}',
                        unit: '단어/분',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildMetricCard(
                        title: '정확한 어휘 사용률',
                        iconAsset: 'lib/assets/personSpeakingIcon.png',
                        value: '${analysisReport?.vocabularyAccuracy.toStringAsFixed(0) ?? '0'}%',
                        unit: '정확도',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                // 나는 얼마나 잘 기록하고 있을까?
                const Text(
                  '나는 얼마나 잘 기록하고 있을까?',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 20),
                // 마지막 행 - 평균 녹음 시간, 출석률
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricCard(
                        title: '평균 녹음 시간',
                        iconAsset: 'lib/assets/timerDotIcon.png',
                        value: analysisReport?.formattedRecordingTime ?? '0분 0초',
                        unit: '',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildMetricCard(
                        title: '출석률',
                        iconAsset: 'lib/assets/documentIcon.png',
                        value: analysisReport?.attendanceString ?? '0회 / 7일',
                        unit: '',
                      ),
                    ),
                  ],
                ),
                            const SizedBox(height: 40),
                          ],
                        ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String iconAsset,
    required String value,
    required String unit,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 제목 영역 (파란색 배경)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          // 내용 영역
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Image.asset(
                  iconAsset,
                  width: 28,
                  height: 28,
                  color: Colors.black87,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        value,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: Colors.black,
                        ),
                      ),
                      if (unit.isNotEmpty)
                        Text(
                          unit,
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
            ),
          ),
        ],
      ),
    );
  }
}
