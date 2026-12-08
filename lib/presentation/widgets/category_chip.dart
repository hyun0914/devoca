import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class CategoryChip extends StatelessWidget {
  final String category;
  final bool small;

  const CategoryChip({super.key, required this.category, this.small = false});

  /// 카테고리 전용 팔레트 (다크 배경에서 읽히는 밝은 톤)
  static const Map<String, Color> _palette = {
    'Git': Color(0xFFF97316),
    'OOP': Color(0xFFA78BFA),
    'Architecture': AppColors.info,
    'DevOps': Color(0xFF14B8A6),
    'Testing': Color(0xFF22C55E),
    'Network': Color(0xFF818CF8),
    'Database': AppColors.warning,
    'Security': Color(0xFFEF4444),
    'Frontend': Color(0xFFEC4899),
    'Config': AppColors.muted,
    'Naming': Color(0xFF22D3EE),
  };

  static Color colorFor(String category) =>
      _palette[category] ?? AppColors.muted;

  @override
  Widget build(BuildContext context) {
    final color = colorFor(category);
    final fontSize = small ? 10.0 : 11.0;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 6 : 8,
        vertical: small ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        border: Border.all(color: color.withValues(alpha: 0.6)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        category,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
