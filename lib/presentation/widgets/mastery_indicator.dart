import 'package:flutter/material.dart';
import '../../domain/models/progress_model.dart';
import '../theme/app_theme.dart';

class MasteryIndicator extends StatelessWidget {
  final WordProgress? progress;
  final bool showCount;

  const MasteryIndicator({super.key, this.progress, this.showCount = true});

  @override
  Widget build(BuildContext context) {
    final correct = progress?.timesCorrect ?? 0;
    final mastered = progress?.isMastered ?? false;
    final color = mastered
        ? AppColors.mastered
        : correct > 0
            ? AppColors.mastered.withValues(alpha: 0.5)
            : AppColors.border;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(mastered ? Icons.star_rounded : Icons.star_outline_rounded,
            size: 16, color: color),
        if (showCount && correct > 0) ...[
          const SizedBox(width: 2),
          Text(
            '$correct',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.muted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}
