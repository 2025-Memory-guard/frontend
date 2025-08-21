import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/app_colors.dart';
import '../providers/signup_provider.dart';

class UserTypeScreen extends ConsumerWidget {
  const UserTypeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),
              Row(
                children: [
                  IconButton(
                    onPressed: () {
                      context.pop();
                    },
                    icon: const Icon(
                      Icons.arrow_back,
                      color: AppColors.coolNeutral10,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        '소리동행',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 48), // IconButton과 균형을 맞추기 위한 공간
                ],
              ),
              const SizedBox(height: 40),
              Text(
                '어떤 사용자이신가요?',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: AppColors.coolNeutral10,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '사용자 유형을 선택해주세요',
                style: TextStyle(fontSize: 16, color: AppColors.coolNeutral6),
              ),
              const SizedBox(height: 60),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _UserTypeCard(
                      title: '기록 동행',
                      subtitle: '나는 목소리를\n남기는 동행자예요',
                      icon: Image.asset(
                        "lib/assets/signupGrandma.png",
                        width: 127,
                        height: 127,
                      ),
                      color: AppColors.primary,
                      onTap: () {
                        ref.read(signupProvider.notifier).reset();
                        ref.read(signupProvider.notifier).setUserType('user');
                        context.push('/name-input?type=user');
                      },
                    ),
                    const SizedBox(height: 20),
                    _UserTypeCard(
                      title: '돌봄 동행',
                      subtitle: '가족 곁에서\n함께하는 동행자예요',
                      icon: Image.asset(
                        "lib/assets/guardYoung.png",
                        width: 127,
                        height: 127,
                      ),
                      color: AppColors.calmBlue6,
                      iconOnRight: true,
                      onTap: () {
                        ref.read(signupProvider.notifier).reset();
                        ref
                            .read(signupProvider.notifier)
                            .setUserType('supporter');
                        context.push('/name-input?type=supporter');
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserTypeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget icon;
  final Color color;
  final VoidCallback onTap;
  final bool iconOnRight;

  const _UserTypeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
    this.iconOnRight = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Color(0x05FBFBFB),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2), width: 1),
        ),
        child: Row(
          children: iconOnRight
              ? [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.black,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 14,
                            color: Color(0xFF46474C),
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  SizedBox(width: 127, height: 127, child: Center(child: icon)),
                ]
              : [
                  SizedBox(width: 127, height: 127, child: Center(child: icon)),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.black,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF46474C),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
        ),
      ),
    );
  }
}
