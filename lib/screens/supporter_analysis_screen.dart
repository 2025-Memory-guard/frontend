import 'package:flutter/material.dart';
import 'package:mental_care/constants/app_colors.dart';
import 'package:mental_care/services/auth_service.dart';
import 'package:mental_care/models/analysis_report.dart';

class SupporterAnalysisScreen extends StatefulWidget {
  const SupporterAnalysisScreen({super.key});

  @override
  State<SupporterAnalysisScreen> createState() =>
      _SupporterAnalysisScreenState();
}

class _SupporterAnalysisScreenState extends State<SupporterAnalysisScreen> {
  DateTime selectedMonth = DateTime(2025, 7);
  AnalysisReport? analysisReport;
  bool isLoading = true;
  String? errorMessage;
  String? wardName;

  void _previousMonth() {
    setState(() {
      selectedMonth = DateTime(selectedMonth.year, selectedMonth.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      selectedMonth = DateTime(selectedMonth.year, selectedMonth.month + 1);
    });
  }

  @override
  void initState() {
    super.initState();
    _loadAnalysisReport();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 화면으로 돌아왔을 때 데이터 새로고침
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadAnalysisReport();
      }
    });
  }

  Future<void> _loadAnalysisReport() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      final reportData = await AuthService.getWardAnalysisReport();
      final settingData = await AuthService.getSupporterSettingData();
      
      setState(() {
        analysisReport = AnalysisReport.fromJson(reportData);
        wardName = settingData['primaryWardUserDto']?['name'] ?? '사용자';
        isLoading = false;
      });
    } catch (e) {
      print('[DEBUG] 분석 리포트 로드 실패: $e');
      setState(() {
        isLoading = false;
        // 에러 메시지를 더 사용자 친화적으로 변경
        if (e.toString().contains('400') || e.toString().contains('404') || 
            e.toString().contains('분석 데이터가 없습니다')) {
          errorMessage = '아직 녹음 기록이 없습니다';
        } else if (e.toString().contains('401') || e.toString().contains('인증')) {
          errorMessage = '로그인이 필요합니다';
        } else if (e.toString().contains('Connection') || e.toString().contains('SocketException')) {
          errorMessage = '인터넷 연결을 확인해주세요';
        } else if (e.toString().contains('서버')) {
          errorMessage = '서버 연결에 실패했습니다';
        } else if (e.toString().contains('피보호자')) {
          errorMessage = '피보호자 정보를 확인해주세요';
        } else {
          errorMessage = '데이터를 불러올 수 없습니다';
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '분석 리포트',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _loadAnalysisReport,
            icon: const Icon(Icons.refresh),
            tooltip: '새로고침',
          ),
        ],
      ),
      backgroundColor: Colors.white,
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : errorMessage != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            errorMessage == '아직 녹음 기록이 없습니다'
                                ? Icons.mic_none_outlined
                                : errorMessage == '피보호자 정보를 확인해주세요'
                                    ? Icons.person_outline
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
                                ? '피보호자가 음성 일기를 녹음하면\n분석 결과를 확인할 수 있어요'
                                : errorMessage == '피보호자 정보를 확인해주세요'
                                    ? '설정에서 피보호자를 등록해주세요'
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
                : SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                const SizedBox(height: 32),
                // 월 선택
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: _previousMonth,
                      icon: Image.asset(
                        'lib/assets/leftArrowIcon.png',
                        width: 24,
                        height: 24,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(8),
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
                            '${selectedMonth.month}월 3주차',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _nextMonth,
                      icon: Image.asset(
                        'lib/assets/rightArrowIcon.png',
                        width: 24,
                        height: 24,
                      ),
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
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          analysisReport?.riskLevel ?? '안정단계',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                // 사용자님의 발화 패턴 요약
                Text(
                  '${wardName ?? '사용자'}님의 발화 패턴 요약',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 20),
                // 첫 번째 행 - 발화량, 발화속도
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
                        title: '발화속도',
                        iconAsset: 'lib/assets/fastForwardIcon.png',
                        value: '${analysisReport?.speakingRate.toStringAsFixed(0) ?? '0'}',
                        unit: '단어/분',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // 두 번째 행 - 평균 무음 길이, 정확한 어휘 사용률
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricCard(
                        title: '평균 무음 길이',
                        iconAsset: 'lib/assets/stopIcon.png',
                        value: '${analysisReport?.avgSilenceDuration.toStringAsFixed(1) ?? '0.0'}',
                        unit: '초',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildMetricCard(
                        title: '정확한 어휘 사용률',
                        iconAsset: 'lib/assets/speakingIcon.png',
                        value: '${analysisReport?.vocabularyAccuracy.toStringAsFixed(0) ?? '0'}%',
                        unit: '정확도',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // 세 번째 행 - 체움음 꽂힌 빈도, 반복 발화
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricCard(
                        title: '체움음 꽂힌 빈도',
                        iconAsset: 'lib/assets/speakingIcon.png',
                        value: '${analysisReport?.fillerFrequency.toStringAsFixed(1) ?? '0.0'}',
                        unit: '회/분',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildMetricCard(
                        title: '반복 발화',
                        iconAsset: 'lib/assets/repeatSpeakIcon.png',
                        value: '${analysisReport?.repetitionRatio.toStringAsFixed(0) ?? '0'}%',
                        unit: '비율',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                // 사용자님의 기록 요약
                Text(
                  '${wardName ?? '사용자'}님의 기록 요약',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 20),
                // 마지막 행 - 평균 녹음 시간, 출석률
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricCard(
                        title: '평균 녹음 시간',
                        iconAsset: 'lib/assets/stopIcon.png',
                        value: analysisReport?.formattedRecordingTime ?? '0분 0초',
                        unit: '',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildMetricCard(
                        title: '출석률',
                        iconAsset: 'lib/assets/calendarIcon.png',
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Image.asset(
                iconAsset,
                width: 24,
                height: 24,
                color: Colors.grey[700],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    if (unit.isNotEmpty)
                      Text(
                        unit,
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
