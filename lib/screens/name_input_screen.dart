import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/app_colors.dart';
import '../widgets/signup_progress_indicator.dart';
import '../providers/signup_provider.dart';

class NameInputScreen extends ConsumerStatefulWidget {
  final String userType;

  const NameInputScreen({Key? key, required this.userType}) : super(key: key);

  @override
  ConsumerState<NameInputScreen> createState() => _NameInputScreenState();
}

class _NameInputScreenState extends ConsumerState<NameInputScreen> {
  final _nameController = TextEditingController();
  bool _isButtonEnabled = false;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_onNameChanged);

    // 기존에 저장된 이름이 있다면 복원
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final signupState = ref.read(signupProvider);
      if (signupState.name.isNotEmpty) {
        _nameController.text = signupState.name;
        _onNameChanged();
      }
    });
  }

  void _onNameChanged() {
    setState(() {
      _isButtonEnabled = _nameController.text.trim().isNotEmpty;
    });
  }

  @override
  void dispose() {
    _nameController.removeListener(_onNameChanged);
    _nameController.dispose();
    super.dispose();
  }

  void _handleNext() {
    if (_isButtonEnabled) {
      // Riverpod 상태에 이름 저장
      ref.read(signupProvider.notifier).setName(_nameController.text.trim());

      // 모든 사용자 타입이 아이디 입력 화면으로 이동
      context.push(
        '/id-input?type=${widget.userType}&name=${Uri.encodeComponent(_nameController.text.trim())}',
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
              const SignupProgressIndicator(currentStep: 1, totalSteps: 3),
              const SizedBox(height: 40),
              // Question
              const Text(
                '성함이 어떻게 되세요?',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.coolNeutral10,
                ),
              ),
              const SizedBox(height: 32),
              // Input field
              TextFormField(
                controller: _nameController,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: '이름을 입력해주세요',
                  hintStyle: TextStyle(
                    color: AppColors.coolNeutral5,
                    fontSize: 16,
                  ),
                  filled: true,
                  fillColor: AppColors.coolNeutral2,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppColors.primary, width: 1),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 18,
                  ),
                ),
                style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.coolNeutral10,
                ),
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _handleNext(),
              ),
              const Spacer(),
              // Next button
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 24.0),
                  child: SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isButtonEnabled ? _handleNext : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isButtonEnabled
                            ? AppColors.primary
                            : AppColors.coolNeutral3,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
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
