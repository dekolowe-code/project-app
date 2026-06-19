import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';

class StarCounter extends StatelessWidget {
  final int stars;
  final VoidCallback? onTap;
  final bool isLarge;

  const StarCounter({
    super.key,
    required this.stars,
    this.onTap,
    this.isLarge = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap?.call();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          horizontal: isLarge ? 16 : 12,
          vertical: isLarge ? 8 : 6,
        ),
        decoration: BoxDecoration(
          gradient: AppColors.gradientGold,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.gold.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.star_rounded,
              color: AppColors.bgBase,
              size: isLarge ? 20 : 16,
            ),
            const SizedBox(width: 4),
            Text(
              '$stars',
              style: TextStyle(
                color: AppColors.bgBase,
                fontSize: isLarge ? 16 : 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
