import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mental_care/constants/app_colors.dart';
import 'package:mental_care/services/auth_service.dart';
import 'package:mental_care/services/token_manager.dart';

class CompanionManagementScreen extends StatefulWidget {
  const CompanionManagementScreen({super.key});

  @override
  State<CompanionManagementScreen> createState() => _CompanionManagementScreenState();
}

class _CompanionManagementScreenState extends State<CompanionManagementScreen> {
  bool isLoading = true;
  String? errorMessage;
  bool isSupporter = false;
  String userName = '';

  // 보호자용 데이터
  List<Map<String, dynamic>> allWards = [];
  List<Map<String, dynamic>> receivedRequests = [];
  List<Map<String, dynamic>> sentRequests = [];

  // 피보호자용 데이터
  List<Map<String, dynamic>> allGuards = [];

  @override
  void initState() {
    super.initState();
    _loadManagementData();
  }
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 화면으로 돌아왔을 때 데이터 새로고침
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadManagementData();
      }
    });
  }

  Future<void> _loadManagementData() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      // 사용자 정보 확인
      final userInfo = await TokenManager.getUserInfo();
      final actualUserType = userInfo['userType'];
      final newIsSupporter = actualUserType == 'guard' || actualUserType == 'ROLE_GUARD';
      final newUserName = userInfo['name'] ?? '사용자';

      print('[DEBUG] 동행자 관리 - 사용자 타입: $actualUserType, 보호자: $newIsSupporter');

      Map<String, dynamic> data;
      if (newIsSupporter) {
        // 보호자용 데이터 로드
        data = await AuthService.getSupporterManagementData();
      } else {
        // 피보호자용 데이터 로드
        data = await AuthService.getWardManagementData();
      }

      // 모든 데이터를 한 번에 업데이트
      if (mounted) {
        setState(() {
          isSupporter = newIsSupporter;
          userName = newUserName;
          
          if (newIsSupporter) {
            allWards = List<Map<String, dynamic>>.from(data['allWards'] ?? []);
          } else {
            allGuards = List<Map<String, dynamic>>.from(data['allGuards'] ?? []);
          }
          
          receivedRequests = List<Map<String, dynamic>>.from(data['allReceivedRequests'] ?? []);
          sentRequests = List<Map<String, dynamic>>.from(data['allSentRequests'] ?? []);
          isLoading = false;
        });
        
        print('[DEBUG] 데이터 새로고침 완료 - 받은요청: ${receivedRequests.length}, 보낸요청: ${sentRequests.length}');
      }
    } catch (e) {
      print('[DEBUG] 동행자 관리 - 에러 발생: $e');
      if (mounted) {
        setState(() {
          isLoading = false;
          errorMessage = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadManagementData,
          color: AppColors.primary,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                // 상단 헤더
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: const Icon(
                        Icons.arrow_back_ios,
                        size: 20,
                        color: AppColors.coolNeutral10,
                      ),
                    ),
                    const Expanded(
                      child: Center(
                        child: Text(
                          '동행자 관리',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppColors.coolNeutral10,
                          ),
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: _loadManagementData,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        child: const Icon(
                          Icons.refresh,
                          size: 20,
                          color: AppColors.coolNeutral10,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),

                // 로딩 상태
                if (isLoading)
                  const Center(child: CircularProgressIndicator())
                // 에러 상태
                else if (errorMessage != null)
                  Center(
                    child: Column(
                      children: [
                        Text(
                          '데이터를 불러올 수 없습니다',
                          style: TextStyle(color: Colors.red),
                        ),
                        TextButton(
                          onPressed: _loadManagementData,
                          child: Text('다시 시도'),
                        ),
                      ],
                    ),
                  )
                // 정상 상태 - 데이터 표시
                else ...[
                  // 동행자 목록 섹션 (보호자는 피보호자, 피보호자는 보호자)
                  Text(
                    isSupporter ? '${userName}님의 피보호자' : '${userName}님의 보호자',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.coolNeutral10,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 연결된 동행자 목록 표시
                  if (isSupporter) ...[
                    // 보호자용 - 피보호자 목록
                    if (allWards.isNotEmpty) ...[
                      // 주요 피보호자를 먼저 표시
                      ...allWards.where((ward) => ward['primary'] == true).map((ward) => _buildCompanionCard(ward, true)),
                      // 나머지 피보호자들 표시
                      ...allWards.where((ward) => ward['primary'] != true).map((ward) => _buildCompanionCard(ward, true)),
                      const SizedBox(height: 8),
                      if (allWards.length > 1) _buildPrimaryWardInfo(),
                    ] else
                      _buildEmptyCompanionCard(),
                  ] else ...[
                    // 피보호자용 - 보호자 목록  
                    if (allGuards.isNotEmpty) ...allGuards.map((guard) => _buildCompanionCard(guard, false))
                    else _buildEmptyCompanionCard(),
                  ],

                  const SizedBox(height: 16),
                  // 동행자 추가하기 버튼
                  GestureDetector(
                    onTap: () => context.push('/companion-search'),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.coolNeutral3, width: 1),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add, size: 20, color: AppColors.coolNeutral7),
                          SizedBox(width: 8),
                          Text(
                            '동행자 추가하기',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: AppColors.coolNeutral7,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),

                  // 받은 요청 섹션
                  const Text(
                    '받은 요청',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.coolNeutral10,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (receivedRequests.isNotEmpty)
                    ...receivedRequests.map((request) => _buildReceivedRequestCard(request))
                  else
                    _buildEmptyRequestCard('받은 요청이 없습니다'),

                  const SizedBox(height: 40),
                  // 보낸 요청 섹션
                  const Text(
                    '보낸 요청',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.coolNeutral10,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (sentRequests.isNotEmpty)
                    ...sentRequests.map((request) => _buildSentRequestCard(request))
                  else
                    _buildEmptyRequestCard('보낸 요청이 없습니다'),
                ],
                const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompanionCard(Map<String, dynamic> companion, bool isWard) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.coolNeutral1,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.person,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '이름 ${companion['name'] ?? '알 수 없음'}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.coolNeutral10,
                  ),
                ),
                if (companion['primary'] == true)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      isWard ? '주요 피보호자' : '주요 보호자',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // 보호자인 경우에만 주요 피보호자 선택 버튼 표시
          if (isSupporter && isWard) ...[
            if (companion['primary'] != true)
              GestureDetector(
                onTap: () => _handleSelectPrimaryWard(companion),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.primary, width: 1),
                  ),
                  child: const Text(
                    '주요 선택',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
          ],
          GestureDetector(
            onTap: () => _handleDisconnectCompanion(companion, isWard),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.coolNeutral1,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.coolNeutral3, width: 1),
              ),
              child: const Text(
                '연결 끊기',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.coolNeutral7,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCompanionCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.coolNeutral1,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Text(
          isSupporter ? '연결된 피보호자가 없습니다' : '연결된 보호자가 없습니다',
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.coolNeutral6,
          ),
        ),
      ),
    );
  }

  Widget _buildPrimaryWardInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2), width: 1),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            size: 20,
            color: AppColors.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '주요 피보호자 안내',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '분석 리포트와 홈 화면에서 주요 피보호자의 정보가 우선적으로 표시됩니다. "주요 선택" 버튼을 눌러 변경할 수 있습니다.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.primary.withValues(alpha: 0.8),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReceivedRequestCard(Map<String, dynamic> request) {
    final status = request['status'] as String;
    final requesterUserId = request['requesterUserId'] as String? ?? '알 수 없음';
    final requestId = request['id'] as int? ?? 0;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.coolNeutral1,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '아이디',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.coolNeutral6,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            requesterUserId,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.coolNeutral10,
            ),
          ),
          const SizedBox(height: 16),
          if (status == 'PENDING')
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _handleRequestAction(requestId, 'REJECTED', requesterUserId),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Center(
                        child: Text(
                          '거절',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _handleRequestAction(requestId, 'ACCEPTED', requesterUserId),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.calmBlue6.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Center(
                        child: Text(
                          '수락',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.calmBlue6,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: status == 'ACCEPTED' ? AppColors.primary.withValues(alpha: 0.1) : AppColors.coolNeutral3,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  status == 'ACCEPTED' ? '수락됨' : '거절됨',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: status == 'ACCEPTED' ? AppColors.primary : AppColors.coolNeutral6,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSentRequestCard(Map<String, dynamic> request) {
    final status = request['status'] as String;
    final receiverUserId = request['receiverUserId'] as String? ?? '알 수 없음';
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.coolNeutral1,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '아이디',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.coolNeutral6,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            receiverUserId,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.coolNeutral10,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: status == 'PENDING' ? AppColors.coolNeutral3 : 
                    status == 'ACCEPTED' ? AppColors.primary.withValues(alpha: 0.1) : 
                    AppColors.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                status == 'PENDING' ? '요청 중' : 
                status == 'ACCEPTED' ? '수락됨' : '거절됨',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: status == 'PENDING' ? AppColors.coolNeutral6 :
                        status == 'ACCEPTED' ? AppColors.primary : AppColors.error,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyRequestCard(String message) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.coolNeutral1,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Text(
          message,
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.coolNeutral6,
          ),
        ),
      ),
    );
  }

  Future<void> _handleRequestAction(int requestId, String action, String requesterUserId) async {
    final actionText = action == 'ACCEPTED' ? '수락' : '거절';
    
    // 확인 다이얼로그 표시
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('요청 $actionText'),
          content: Text('$requesterUserId님의 동행 요청을 $actionText하시겠습니까?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('취소'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(actionText),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    // 로딩 다이얼로그 표시
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          content: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 16),
              Text('요청을 ${actionText}하는 중...'),
            ],
          ),
        );
      },
    );

    try {
      String responseMessage;
      if (isSupporter) {
        // 보호자용 API 호출
        responseMessage = await AuthService.updateRequestStatus(requestId, action);
      } else {
        // 피보호자용 API 호출
        responseMessage = await AuthService.updateWardRequestStatus(requestId, action);
      }

      // 로딩 다이얼로그 닫기
      if (mounted) Navigator.of(context).pop();

      // 성공 시 데이터 새로고침 후 메시지 표시
      if (mounted) {
        await _loadManagementData(); // 새로고침 완료 대기
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(responseMessage.isNotEmpty ? responseMessage : '요청이 ${actionText}되었습니다'),
            backgroundColor: AppColors.primary,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print('[DEBUG] 요청 처리 중 에러: $e');
      
      // 로딩 다이얼로그 닫기
      if (mounted) Navigator.of(context).pop();

      // 에러 발생 시에도 데이터 새로고침 (상태가 변경되었을 수 있음)
      if (mounted) {
        await _loadManagementData();
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('요청 ${actionText}에 실패했습니다: ${e.toString()}'),
            backgroundColor: AppColors.error,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _handleSelectPrimaryWard(Map<String, dynamic> ward) async {
    final wardName = ward['name'] ?? '알 수 없음';
    final wardId = ward['userId']?.toString();
    
    if (wardId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('피보호자 정보를 찾을 수 없습니다'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    
    // 확인 다이얼로그 표시
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('주요 피보호자 선택'),
          content: Text('$wardName님을 주요 피보호자로 선택하시겠습니까?\n\n분석 리포트와 홈 화면에서 이 피보호자의 정보가 우선적으로 표시됩니다.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('취소'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('선택'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    // 로딩 다이얼로그 표시
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          content: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 16),
              Text('주요 피보호자를 설정하는 중...'),
            ],
          ),
        );
      },
    );

    try {
      final responseMessage = await AuthService.selectWard(wardId);
      
      // 로딩 다이얼로그 닫기
      if (mounted) Navigator.of(context).pop();

      // 성공 시 데이터 새로고침 후 메시지 표시
      if (mounted) {
        await _loadManagementData();
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(responseMessage.isNotEmpty ? responseMessage : '$wardName님이 주요 피보호자로 설정되었습니다'),
            backgroundColor: AppColors.primary,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print('[DEBUG] 주요 피보호자 선택 중 에러: $e');
      
      // 로딩 다이얼로그 닫기
      if (mounted) Navigator.of(context).pop();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('주요 피보호자 설정에 실패했습니다: ${e.toString()}'),
            backgroundColor: AppColors.error,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _handleDisconnectCompanion(Map<String, dynamic> companion, bool isWard) async {
    final companionName = companion['name'] ?? '알 수 없음';
    final companionType = isWard ? '피보호자' : '보호자';
    
    // 확인 다이얼로그 표시
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('$companionType 연결 끊기'),
          content: Text('$companionName님과의 연결을 끊으시겠습니까?\n\n연결을 끊으면 더 이상 서로의 정보를 확인할 수 없습니다.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('취소'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: const Text('연결 끊기'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    // TODO: 연결 끊기 API 구현 필요
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('연결 끊기 기능은 아직 구현되지 않았습니다'),
        backgroundColor: AppColors.error,
      ),
    );
  }
}
