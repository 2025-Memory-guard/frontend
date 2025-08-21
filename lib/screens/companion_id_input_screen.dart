import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/app_colors.dart';
import '../widgets/signup_progress_indicator.dart';
import '../providers/signup_provider.dart';
import '../services/auth_service.dart';

class CompanionIdInputScreen extends ConsumerStatefulWidget {
  final String userType;
  final String name;

  const CompanionIdInputScreen({
    super.key,
    required this.userType,
    required this.name,
  });

  @override
  ConsumerState<CompanionIdInputScreen> createState() => _CompanionIdInputScreenState();
}

class _CompanionIdInputScreenState extends ConsumerState<CompanionIdInputScreen> {
  final _companionIdController = TextEditingController();
  bool _isButtonEnabled = false;
  bool _isVerifying = false;
  bool _isVerified = false;
  String? _errorMessage;
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _companionIdController.addListener(_onIdChanged);
  }

  void _onIdChanged() {
    setState(() {
      _isButtonEnabled = _companionIdController.text.trim().isNotEmpty;
      _isVerified = false;
      _errorMessage = null;
    });
  }

  @override
  void dispose() {
    _companionIdController.removeListener(_onIdChanged);
    _companionIdController.dispose();
    super.dispose();
  }

  Future<void> _verifyCompanionId() async {
    if (!_isButtonEnabled) return;

    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    try {
      final companionId = _companionIdController.text.trim();
      
      // 보호자인 경우 피보호자 검색 API 호출
      if (widget.userType == 'supporter') {
        final searchResult = await AuthService.searchWard(companionId);
        
        if (searchResult == null) {
          throw Exception('해당 ID의 동반자를 찾을 수 없습니다.');
        }
        
        // 검색 성공
        if (mounted) {
          setState(() {
            _isVerifying = false;
            _isVerified = true;
            // Riverpod 상태에 동반자 ID 저장
            ref.read(signupProvider.notifier).setConnectedWardId(companionId);
          });
        }
      } else {
        // 피보호자인 경우 보호자 검색 API 호출
        final searchResult = await AuthService.searchGuard(companionId);
        
        if (searchResult == null) {
          throw Exception('해당 ID의 보호자를 찾을 수 없습니다.');
        }
        
        // 검색 성공
        if (mounted) {
          setState(() {
            _isVerifying = false;
            _isVerified = true;
            // Riverpod 상태에 동반자 ID 저장
            ref.read(signupProvider.notifier).setConnectedWardId(companionId);
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isVerifying = false;
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
          _isVerified = false;
        });
      }
    }
  }

  void _handleNext() {
    if (_isVerified) {
      // 다음 단계로 이동 (ID 입력 화면으로)
      context.push(
        '/id-input?type=${widget.userType}&name=${Uri.encodeComponent(widget.name)}'
      );
    }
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
            Icons.arrow_back,
            color: AppColors.coolNeutral10,
          ),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          '소리동행',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 24,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              // Progress Bar
              const SignupProgressIndicator(
                currentStep: 1,
                totalSteps: 3,
              ),
              const SizedBox(height: 40),
              // Question
              const Text(
                '동반자 ID를 입력해주세요',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.coolNeutral10,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '보호자로 가입하시려면 연결할 동반자의\nID를 입력해주세요.',
                style: TextStyle(
                  fontSize: 16,
                  color: AppColors.coolNeutral6,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 32),
              // Input field
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _errorMessage != null 
                      ? AppColors.error.withValues(alpha: 0.05)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: _errorMessage != null 
                        ? AppColors.error 
                        : AppColors.coolNeutral3,
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _companionIdController,
                        autofocus: true,
                        decoration: InputDecoration(
                          hintText: '동반자의 ID를 입력해주세요',
                          hintStyle: TextStyle(
                            color: AppColors.coolNeutral5,
                            fontSize: 15,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                        ),
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppColors.coolNeutral10,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _isVerified
                        ? Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppColors.calmBlue6,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              '확인완료',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          )
                        : ElevatedButton(
                            onPressed: _isButtonEnabled && !_isVerifying
                                ? _verifyCompanionId
                                : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isButtonEnabled
                                  ? AppColors.primary
                                  : AppColors.coolNeutral3,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                              minimumSize: const Size(0, 40),
                            ),
                            child: _isVerifying
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    '확인',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          ),
                    const SizedBox(width: 8),
                  ],
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(left: 4.0),
                  child: Row(
                    children: [
                      const Text(
                        '* ',
                        style: TextStyle(
                          color: AppColors.error,
                          fontSize: 14,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const Spacer(),
              // 다음 버튼
              Padding(
                padding: const EdgeInsets.only(bottom: 32.0),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isVerified ? _handleNext : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isVerified 
                          ? AppColors.primary 
                          : AppColors.coolNeutral3,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      '다음',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}