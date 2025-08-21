import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mental_care/constants/app_colors.dart';
import 'package:mental_care/services/auth_service.dart';
import 'package:mental_care/services/token_manager.dart';

class UnifiedSettingScreen extends StatefulWidget {
  final bool isSupporter;

  const UnifiedSettingScreen({super.key, this.isSupporter = false});

  @override
  State<UnifiedSettingScreen> createState() => _UnifiedSettingScreenState();
}

class _UnifiedSettingScreenState extends State<UnifiedSettingScreen> {
  bool isLoading = true;
  String? errorMessage;

  // 피보호자 데이터
  List<Map<String, dynamic>> guardians = [];

  // 보호자 데이터
  String userName = '';
  Map<String, dynamic>? primaryWard;
  List<Map<String, dynamic>> availableWards = [];

  // 실제 사용자 타입
  bool isActualSupporter = false;

  @override
  void initState() {
    super.initState();
    _loadSettingData();
  }

  Future<void> _loadSettingData() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      print('[DEBUG] 설정 화면 - widget.isSupporter: ${widget.isSupporter}');

      // 사용자 정보 확인
      final userInfo = await TokenManager.getUserInfo();
      print('[DEBUG] 설정 화면 - 사용자 정보: $userInfo');

      // 실제 사용자 타입 확인
      final actualUserType = userInfo['userType'];
      isActualSupporter =
          actualUserType == 'guard' || actualUserType == 'ROLE_GUARD';

      print('[DEBUG] 설정 화면 - 실제 사용자 타입: $actualUserType');
      print('[DEBUG] 설정 화면 - 실제 보호자 여부: $isActualSupporter');

      if (isActualSupporter) {
        print('[DEBUG] 설정 화면 - 보호자 설정 데이터 요청');
        // 보호자 설정 데이터 로드
        final settingData = await AuthService.getSupporterSettingData();
        // 보호자 관리 데이터 로드 (전체 피보호자 목록)
        final managementData = await AuthService.getSupporterManagementData();
        setState(() {
          userName = settingData['userName'] ?? '';
          primaryWard = settingData['primaryWardUserDto'];
          availableWards = (managementData['wards'] as List?)?.cast<Map<String, dynamic>>() ?? [];
          isLoading = false;
        });
      } else {
        print('[DEBUG] 설정 화면 - 피보호자 설정 데이터 요청');
        // 피보호자 설정 데이터 로드
        final data = await AuthService.getWardSettingData();
        setState(() {
          guardians = data;
          isLoading = false;
        });
      }
    } catch (e) {
      print('[DEBUG] 설정 화면 - 에러 발생: $e');
      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  Future<void> _selectWard(String wardId) async {
    try {
      final result = await AuthService.selectWard(wardId);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result),
          backgroundColor: Colors.green,
        ),
      );
      // 데이터 새로고침
      await _loadSettingData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('피보호자 선택 실패: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showWardSelectionDialog() {
    if (availableWards.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('선택할 수 있는 피보호자가 없습니다.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('피보호자 선택'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: availableWards.length,
              itemBuilder: (context, index) {
                final ward = availableWards[index];
                final isSelected = primaryWard?['wardId'] == ward['wardId'];
                
                return ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        ward['name']?.substring(0, 1) ?? '',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  title: Text(
                    ward['name'] ?? '',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    'ID: ${ward['userId'] ?? ''}',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                  trailing: isSelected
                      ? Icon(
                          Icons.check_circle,
                          color: AppColors.primary,
                        )
                      : const Icon(
                          Icons.radio_button_unchecked,
                          color: Colors.grey,
                        ),
                  onTap: () {
                    Navigator.of(context).pop();
                    _selectWard(ward['wardId'].toString());
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('취소'),
            ),
          ],
        );
      },
    );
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
                // 상단 헤더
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
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Image.asset("lib/assets/alertOff.png"),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                // 인사말 카드
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '안녕하세요,',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            isActualSupporter
                                ? '${userName.isNotEmpty ? userName : '보호자'}님!'
                                : '사용자님!',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      ElevatedButton(
                        onPressed: () {},
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              '회원 정보 관리',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(Icons.chevron_right, color: Colors.grey[400]),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),

                // 로딩 또는 에러 처리
                if (isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (errorMessage != null) ...[
                  // 에러 메시지 및 재시도 버튼
                  Center(
                    child: Column(
                      children: [
                        Text(
                          '데이터를 불러올 수 없습니다',
                          style: TextStyle(color: Colors.red),
                        ),
                        TextButton(
                          onPressed: _loadSettingData,
                          child: Text('다시 시도'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                  // 에러 상태에서도 설정 메뉴 표시
                  Text(
                    '설정',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildSettingItem('공지사항'),
                  _buildSettingItem('알림'),
                  _buildSettingItem('약관 및 정책'),
                  _buildSettingItem('문의'),
                  _buildLogoutItem(context),
                  _buildSettingItem('탈퇴하기'),
                ] else ...[
                  // 동반자 관리 섹션

                  // 보호자용 - 동행자 관리 (피보호자 목록)
                  if (isActualSupporter) ...[
                    // 동행자 관리 헤더와 선택 버튼
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          onTap: () => context.push('/companion-management'),
                          child: Row(
                            children: [
                              Text(
                                '동행자 관리',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(Icons.chevron_right, color: Colors.grey[400], size: 20),
                            ],
                          ),
                        ),
                        if (availableWards.length > 1)
                          ElevatedButton.icon(
                            onPressed: _showWardSelectionDialog,
                            icon: const Icon(Icons.swap_horiz, size: 16),
                            label: const Text('선택'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              textStyle: const TextStyle(fontSize: 12),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // 피보호자 카드 또는 빈 상태 표시
                    if (primaryWard != null)
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 50,
                                  height: 50,
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.2,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.person,
                                    color: AppColors.primary,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '이름 ${primaryWard!['name'] ?? ''}',
                                        style: const TextStyle(
                                          fontSize: 16,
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
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey[300]!),
                              ),
                              child: const Center(
                                child: Text(
                                  '연결 끊기',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.grey,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      // 연결된 피보호자가 없을 때
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            '연결된 동행자가 없습니다',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                        ),
                      ),
                  ],

                  // 피보호자용 - 보호자 목록
                  if (!isActualSupporter) ...[
                    // 보호자 관리 헤더 추가
                    GestureDetector(
                      onTap: () => context.push('/companion-management'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '보호자 관리',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Icon(Icons.chevron_right, color: Colors.grey[400]),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // 보호자 목록
                    ...guardians
                        .map(
                          (guardian) => Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.grey[50],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 50,
                                      height: 50,
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withValues(
                                          alpha: 0.2,
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Center(
                                        child: Text(
                                          guardian['name']?.substring(0, 1) ??
                                              '',
                                          style: TextStyle(
                                            color: AppColors.primary,
                                            fontSize: 20,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            guardian['name'] ?? '',
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'ID: ${guardian['userId'] ?? ''}',
                                            style: const TextStyle(
                                              fontSize: 14,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Colors.grey[300]!,
                                    ),
                                  ),
                                  child: const Center(
                                    child: Text(
                                      '연결 끊기',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  ],

                  const SizedBox(height: 40),
                  // 설정 메뉴
                  Text(
                    '설정',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildSettingItem('공지사항'),
                  _buildSettingItem('알림'),
                  _buildSettingItem('약관 및 정책'),
                  _buildSettingItem('문의'),
                  _buildLogoutItem(context),
                  _buildSettingItem('탈퇴하기'),
                ],
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSettingItem(String title) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {},
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogoutItem(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () async {
          // 로그아웃 확인 다이얼로그
          showDialog(
            context: context,
            builder: (BuildContext context) {
              return AlertDialog(
                title: const Text('로그아웃'),
                content: const Text('정말 로그아웃하시겠습니까?'),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    child: const Text('취소'),
                  ),
                  TextButton(
                    onPressed: () async {
                      Navigator.of(context).pop();
                      // 로그아웃 처리
                      await AuthService.logout();
                      if (context.mounted) {
                        context.go('/login');
                      }
                    },
                    child: const Text(
                      '로그아웃',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              );
            },
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '로그아웃',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.red[600],
                ),
              ),
              Icon(Icons.logout, color: Colors.red[400]),
            ],
          ),
        ),
      ),
    );
  }
}
