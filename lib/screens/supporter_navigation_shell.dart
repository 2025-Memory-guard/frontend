import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mental_care/constants/app_colors.dart';

class SupporterNavigationShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const SupporterNavigationShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withValues(alpha: 0.1),
              spreadRadius: 1,
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          bottom: false,  // SafeArea bottom을 비활성화
          child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom), // 수동으로 bottom padding 추가
            child: Container(
              height: 60,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                _buildNavItem(
                  index: 0,
                  icon: Icons.home,
                  label: '홈',
                  isSelected: navigationShell.currentIndex == 0,
                  onTap: () => navigationShell.goBranch(
                    0,
                    initialLocation: navigationShell.currentIndex == 0,
                  ),
                ),
                _buildNavItem(
                  index: 1,
                  customIcon: "lib/assets/diagramIcon.png",
                  label: '분석',
                  isSelected: navigationShell.currentIndex == 1,
                  onTap: () => navigationShell.goBranch(
                    1,
                    initialLocation: navigationShell.currentIndex == 1,
                  ),
                ),
                _buildNavItem(
                  index: 2,
                  icon: Icons.calendar_today,
                  label: '달력',
                  isSelected: navigationShell.currentIndex == 2,
                  onTap: () => navigationShell.goBranch(
                    2,
                    initialLocation: navigationShell.currentIndex == 2,
                  ),
                ),
                _buildNavItem(
                  index: 3,
                  icon: Icons.settings,
                  label: '설정',
                  isSelected: navigationShell.currentIndex == 3,
                  onTap: () => navigationShell.goBranch(
                    3,
                    initialLocation: navigationShell.currentIndex == 3,
                  ),
                ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    IconData? icon,
    String? customIcon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (customIcon != null)
              Image.asset(
                customIcon,
                width: 22,
                height: 22,
                color: isSelected ? Colors.white : AppColors.primary,
              )
            else
              Icon(
                icon,
                size: 22,
                color: isSelected ? Colors.white : AppColors.primary,
              ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: isSelected ? Colors.white : AppColors.primary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
