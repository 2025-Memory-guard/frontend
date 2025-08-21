import 'package:flutter/material.dart';
import 'package:mental_care/constants/app_colors.dart';
import 'package:mental_care/services/auth_service.dart';
import 'package:mental_care/services/token_manager.dart';

class CompanionSearchScreen extends StatefulWidget {
  const CompanionSearchScreen({super.key});

  @override
  State<CompanionSearchScreen> createState() => _CompanionSearchScreenState();
}

class _CompanionSearchScreenState extends State<CompanionSearchScreen> {
  final _searchController = TextEditingController();
  bool _isLoading = false;
  bool _hasSearched = false;
  Map<String, dynamic>? _searchResult;
  String? _errorMessage;
  bool _isSupporter = false;
  
  // 이미 보낸 요청 목록 (receiverUserId들)
  Set<String> _sentRequestUserIds = {};
  bool _isLoadingRequests = true;

  @override
  void initState() {
    super.initState();
    _loadUserTypeAndRequests();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUserTypeAndRequests() async {
    try {
      // 사용자 정보 확인
      final userInfo = await TokenManager.getUserInfo();
      final actualUserType = userInfo['userType'];
      final isSupporter = actualUserType == 'guard' || actualUserType == 'ROLE_GUARD';
      
      setState(() {
        _isSupporter = isSupporter;
      });
      
      print('[DEBUG] 동행자 검색 - 사용자 타입: $actualUserType, 보호자: $_isSupporter');

      // 이미 보낸 요청 목록 로드
      await _loadSentRequests();
      
    } catch (e) {
      print('[DEBUG] 동행자 검색 - 사용자 타입/요청 로드 실패: $e');
      setState(() {
        _isLoadingRequests = false;
      });
    }
  }

  Future<void> _loadSentRequests() async {
    try {
      Map<String, dynamic> managementData;
      if (_isSupporter) {
        managementData = await AuthService.getSupporterManagementData();
      } else {
        managementData = await AuthService.getWardManagementData();
      }

      // 보낸 요청에서 receiverUserId들을 추출
      final sentRequests = List<Map<String, dynamic>>.from(managementData['allSentRequests'] ?? []);
      final sentUserIds = sentRequests
          .map((request) => request['receiverUserId'] as String?)
          .where((userId) => userId != null)
          .cast<String>()
          .toSet();

      setState(() {
        _sentRequestUserIds = sentUserIds;
        _isLoadingRequests = false;
      });

      print('[DEBUG] 동행자 검색 - 이미 보낸 요청 목록: $_sentRequestUserIds');
    } catch (e) {
      print('[DEBUG] 동행자 검색 - 보낸 요청 목록 로드 실패: $e');
      setState(() {
        _isLoadingRequests = false;
      });
    }
  }

  Future<void> _performSearch() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _searchResult = null;
    });

    try {
      Map<String, dynamic>? result;
      if (_isSupporter) {
        // 보호자는 피보호자 검색
        result = await AuthService.searchWard(query);
      } else {
        // 피보호자는 보호자 검색
        result = await AuthService.searchGuard(query);
      }

      setState(() {
        _searchResult = result;
        _hasSearched = true;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _hasSearched = true;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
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
                        '동행자 추가',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: AppColors.coolNeutral10,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 20), // 균형을 위한 여백
                ],
              ),
              const SizedBox(height: 32),
              // 안내 텍스트
              Text(
                _isSupporter 
                    ? '피보호자 아이디로 검색하세요' 
                    : '보호자 아이디로 검색하세요',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: AppColors.coolNeutral10,
                ),
              ),
              const SizedBox(height: 24),
              // 검색 입력 필드
              Container(
                decoration: BoxDecoration(
                  color: AppColors.coolNeutral1,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: AppColors.coolNeutral3,
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(left: 20),
                      child: Icon(
                        Icons.search,
                        size: 20,
                        color: AppColors.coolNeutral6,
                      ),
                    ),
                    Expanded(
                      child: TextFormField(
                        controller: _searchController,
                        onFieldSubmitted: (_) => _performSearch(),
                        decoration: InputDecoration(
                          hintText: _isSupporter ? 'ward001' : 'guardian01',
                          hintStyle: const TextStyle(
                            color: AppColors.coolNeutral6,
                            fontSize: 15,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                        ),
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppColors.coolNeutral10,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: _performSearch,
                      child: const Padding(
                        padding: EdgeInsets.only(right: 20),
                        child: Icon(
                          Icons.search,
                          size: 20,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              
              // 검색 결과 영역
              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else if (_hasSearched) ...[
                if (_errorMessage != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.error.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline, color: AppColors.error),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '검색 결과를 찾을 수 없습니다',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (_searchResult != null)
                  _buildSearchResult(_searchResult!)
                else
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.coolNeutral1,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Text(
                        '검색 결과가 없습니다',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.coolNeutral6,
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchResult(Map<String, dynamic> result) {
    final userId = result['userId'] as String? ?? '';
    final name = result['name'] as String? ?? '';
    final isPrimary = result['primary'] as bool? ?? false;
    
    // 이미 요청을 보낸 사용자인지 확인
    final isAlreadyRequested = _sentRequestUserIds.contains(userId);

    return Container(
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
                  '아이디 $userId',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.coolNeutral10,
                  ),
                ),
                if (name.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    '이름 $name',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.coolNeutral7,
                    ),
                  ),
                ],
                if (isPrimary) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      _isSupporter ? '주요 피보호자' : '주요 보호자',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          // 이미 요청을 보낸 경우와 아닌 경우 다른 UI 표시
          if (isAlreadyRequested)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: AppColors.coolNeutral3,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                '요청됨',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.coolNeutral6,
                ),
              ),
            )
          else
            GestureDetector(
              onTap: () => _sendRequest(result),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.calmBlue6.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  '요청하기',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.calmBlue6,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _sendRequest(Map<String, dynamic> targetUser) async {
    final targetUserId = targetUser['userId'] as String;
    final targetName = targetUser['name'] as String? ?? '';
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('동행 요청'),
          content: Text(
            _isSupporter 
                ? '$targetName($targetUserId)님에게 동행 요청을 보내시겠습니까?'
                : '$targetName($targetUserId)님에게 동행 요청을 보내시겠습니까?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('취소'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop(); // 다이얼로그 닫기
                
                // 로딩 다이얼로그 표시
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (BuildContext context) {
                    return const AlertDialog(
                      content: Row(
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(width: 16),
                          Text('요청을 보내는 중...'),
                        ],
                      ),
                    );
                  },
                );

                try {
                  String responseMessage;
                  if (_isSupporter) {
                    // 보호자 -> 피보호자 요청
                    responseMessage = await AuthService.sendWardRequest(targetUserId);
                  } else {
                    // 피보호자 -> 보호자 요청
                    responseMessage = await AuthService.sendGuardRequest(targetUserId);
                  }

                  // 로딩 다이얼로그 닫기
                  if (context.mounted) Navigator.of(context).pop();

                  // 성공 메시지 표시 및 요청 목록 업데이트
                  if (context.mounted) {
                    // 보낸 요청 목록에 추가
                    setState(() {
                      _sentRequestUserIds.add(targetUserId);
                    });
                    
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(responseMessage.isNotEmpty ? responseMessage : '동행 요청을 보냈습니다'),
                        backgroundColor: AppColors.primary,
                      ),
                    );
                    Navigator.of(context).pop(); // 검색 화면도 닫기
                  }
                } catch (e) {
                  // 로딩 다이얼로그 닫기
                  if (context.mounted) Navigator.of(context).pop();

                  // 에러 메시지 표시
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('요청 전송에 실패했습니다: ${e.toString()}'),
                        backgroundColor: AppColors.error,
                      ),
                    );
                  }
                }
              },
              child: const Text('요청하기'),
            ),
          ],
        );
      },
    );
  }
}