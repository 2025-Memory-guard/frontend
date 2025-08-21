import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/app_colors.dart';
import '../widgets/signup_progress_indicator.dart';
import '../providers/signup_provider.dart';
import '../services/auth_service.dart';

class PasswordInputScreen extends ConsumerStatefulWidget {
  final String userType;
  final String name;
  final String id;

  const PasswordInputScreen({
    Key? key,
    required this.userType,
    required this.name,
    required this.id,
  }) : super(key: key);

  @override
  ConsumerState<PasswordInputScreen> createState() =>
      _PasswordInputScreenState();
}

class _PasswordInputScreenState extends ConsumerState<PasswordInputScreen> {
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  bool _isButtonEnabled = false;
  String? _errorMessage;
  bool _isLoading = false;
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(_onPasswordChanged);
    _confirmPasswordController.addListener(_onPasswordChanged);

    // 기존에 저장된 비밀번호가 있다면 복원
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final signupState = ref.read(signupProvider);
      if (signupState.password.isNotEmpty) {
        _passwordController.text = signupState.password;
        _confirmPasswordController.text = signupState.password;
        _onPasswordChanged();
      }
    });
  }

  void _onPasswordChanged() {
    setState(() {
      final password = _passwordController.text.trim();
      final confirmPassword = _confirmPasswordController.text.trim();

      _isButtonEnabled =
          password.length >= 8 &&
          confirmPassword.isNotEmpty &&
          password == confirmPassword;

      // 비밀번호 확인 필드에 입력이 있고 비밀번호가 다를 때 에러 메시지 표시
      if (confirmPassword.isNotEmpty && password != confirmPassword) {
        _errorMessage = '비밀번호가 일치하지 않습니다.';
      } else if (password.isNotEmpty && password.length < 8) {
        _errorMessage = '비밀번호는 8자 이상이어야 합니다.';
      } else {
        _errorMessage = null;
      }
    });
  }

  @override
  void dispose() {
    _passwordController.removeListener(_onPasswordChanged);
    _confirmPasswordController.removeListener(_onPasswordChanged);
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleNext() async {
    if (!_isButtonEnabled || _isLoading) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Riverpod 상태에 비밀번호 저장
      ref
          .read(signupProvider.notifier)
          .setPassword(_passwordController.text.trim());

      final signupState = ref.read(signupProvider);

      if (widget.userType == 'supporter') {
        // 보호자 회원가입
        await _authService.signupGuard(
          userId: widget.id,
          username: widget.name,
          password: _passwordController.text.trim(),
        );
      } else {
        // 일반 사용자(피보호자) 회원가입
        await _authService.signupWard(
          userId: widget.id,
          username: widget.name,
          password: _passwordController.text.trim(),
        );
      }

      // 회원가입 완료 후 로그인 화면으로 이동
      if (mounted) context.go('/login');
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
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
              const SignupProgressIndicator(currentStep: 3, totalSteps: 3),
              const SizedBox(height: 40),
              // Question
              const Text(
                '비밀번호를 설정해주세요',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.coolNeutral10,
                ),
              ),
              const SizedBox(height: 32),
              // Password input field
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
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
                        controller: _passwordController,
                        obscureText: !_isPasswordVisible,
                        decoration: InputDecoration(
                          hintText: '비밀번호를 입력해주세요',
                          hintStyle: TextStyle(
                            color: AppColors.coolNeutral5,
                            fontSize: 15,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 16,
                          ),
                        ),
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppColors.coolNeutral10,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 16.0),
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _isPasswordVisible = !_isPasswordVisible;
                          });
                        },
                        child: Image.asset(
                          _isPasswordVisible
                              ? 'lib/assets/eyesOn.png'
                              : 'lib/assets/eyesOff.png',
                          width: 20,
                          height: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Guide text
              Padding(
                padding: const EdgeInsets.only(left: 4.0),
                child: Text(
                  '* 가이드 문구를 입력해주세요',
                  style: TextStyle(color: AppColors.coolNeutral6, fontSize: 12),
                ),
              ),
              const SizedBox(height: 20),
              // Confirm password input field
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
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
                        controller: _confirmPasswordController,
                        obscureText: !_isConfirmPasswordVisible,
                        decoration: InputDecoration(
                          hintText: '비밀번호 재확인',
                          hintStyle: TextStyle(
                            color: AppColors.coolNeutral5,
                            fontSize: 15,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 16,
                          ),
                        ),
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppColors.coolNeutral10,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 16.0),
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _isConfirmPasswordVisible =
                                !_isConfirmPasswordVisible;
                          });
                        },
                        child: Image.asset(
                          _isConfirmPasswordVisible
                              ? 'lib/assets/eyesOn.png'
                              : 'lib/assets/eyesOff.png',
                          width: 20,
                          height: 20,
                        ),
                      ),
                    ),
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
              // Next button
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 24.0),
                  child: SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isButtonEnabled && !_isLoading
                          ? _handleNext
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isButtonEnabled
                            ? AppColors.primary
                            : AppColors.coolNeutral3,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : Text(
                              '다음',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: _isButtonEnabled
                                    ? Colors.white
                                    : AppColors.coolNeutral5,
                              ),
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
