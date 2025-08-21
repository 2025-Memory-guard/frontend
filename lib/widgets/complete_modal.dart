import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mental_care/constants/app_colors.dart';

class CompleteModal extends StatelessWidget {
  final VoidCallback onClose;
  final int? consecutiveRecordingDays;
  final int? audioId;

  const CompleteModal({
    super.key,
    required this.onClose,
    this.consecutiveRecordingDays,
    this.audioId,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            '기록이 완료되었어요',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            consecutiveRecordingDays != null && consecutiveRecordingDays! > 0
                ? '${consecutiveRecordingDays}일 연속 기록 중이에요!'
                : '첫 번째 기록이 완료되었어요!',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          Container(
            width: 80,
            height: 80,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check,
              color: Colors.white,
              size: 40,
            ),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                if (audioId != null) {
                  context.go('/record-test?audioId=$audioId');
                } else {
                  context.go('/record-test');
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: const Text(
                '다음으로',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}