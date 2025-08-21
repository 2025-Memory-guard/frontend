import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/app_colors.dart';
import '../widgets/signup_progress_indicator.dart';
import '../providers/signup_provider.dart';
import '../services/auth_service.dart';
import 'package:http/http.dart' as http;

class IdInputScreen extends ConsumerStatefulWidget {
  final String userType;
  final String name;

  const IdInputScreen({Key? key, required this.userType, required this.name})
    : super(key: key);

  @override
  ConsumerState<IdInputScreen> createState() => _IdInputScreenState();
}

class _IdInputScreenState extends ConsumerState<IdInputScreen> {
  final _idController = TextEditingController();
  bool _isButtonEnabled = false;
  bool _isChecking = false;
  bool _isDuplicateChecked = false;
  String? _errorMessage;
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _idController.addListener(_onIdChanged);

    // 기존에 저장된 아이디가 있다면 복원
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final signupState = ref.read(signupProvider);
      if (signupState.userId.isNotEmpty) {
        _idController.text = signupState.userId;
        _onIdChanged();
      }
    });
  }

  void _onIdChanged() {
    setState(() {
      _isButtonEnabled = true;
      _isDuplicateChecked = false;
      _errorMessage = null;
    });
  }

  @override
  void dispose() {
    _idController.removeListener(_onIdChanged);
    _idController.dispose();
    super.dispose();
  }

  Future<void> _checkDuplicate() async {
    if (!_isButtonEnabled) return;

    setState(() {
      _isChecking = true;
      _errorMessage = null;
    });

    try {
      final exists = await AuthService.checkUserIdExists(
        _idController.text.trim(),
      );

      if (mounted) {
        setState(() {
          _isChecking = false;
          if (exists) {
            _errorMessage = '이미 사용 중인 아이디입니다.';
            _isDuplicateChecked = false;
          } else {
            _isDuplicateChecked = true;
            // Riverpod 상태에 아이디 저장
            ref
                .read(signupProvider.notifier)
                .setUserId(_idController.text.trim());
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isChecking = false;
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
          _isDuplicateChecked = false;
        });
      }
    }
  }

  void _handleNext() {
    // 다음 단계로 이동 (비밀번호 입력 화면으로)
    context.push(
      '/password-input?type=${widget.userType}&name=${Uri.encodeComponent(widget.name)}&id=${Uri.encodeComponent(_idController.text.trim())}',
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
          icon: const Icon(Icons.arrow_back, color: AppColors.coolNeutral10),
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
              const SignupProgressIndicator(currentStep: 2, totalSteps: 3),
              const SizedBox(height: 40),
              // Question
              const Text(
                '아이디를 입력해주세요',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.coolNeutral10,
                ),
              ),
              const SizedBox(height: 32),
              // Input field with duplicate check button inside one container
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _errorMessage != null
                      ? AppColors.error.withOpacity(0.05)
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
                        controller: _idController,
                        autofocus: true,
                        decoration: InputDecoration(
                          hintText: '영어와 숫자를 조합하여 6자 이상',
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
                    _isDuplicateChecked
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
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
                            onPressed: _isButtonEnabled && !_isChecking
                                ? _checkDuplicate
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
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 10,
                              ),
                              minimumSize: const Size(0, 40),
                            ),
                            child: _isChecking
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    '중복확인',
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
                        style: TextStyle(color: AppColors.error, fontSize: 14),
                      ),
                      Text(
                        _errorMessage!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 14,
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
                    onPressed: _isDuplicateChecked ? _handleNext : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isDuplicateChecked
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
