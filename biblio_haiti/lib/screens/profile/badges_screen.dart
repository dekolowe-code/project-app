import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';

class BadgesScreen extends StatelessWidget {
  const BadgesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
        title: const Text('Mes Badges'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            childAspectRatio: 0.8,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
          ),
          itemCount: AppConstants.badges.length,
          itemBuilder: (context, index) {
            final badge = AppConstants.badges[index];
            return _buildBadgeCard(context, badge);
          },
        ),
      ),
    );
  }

  Widget _buildBadgeCard(BuildContext context, Map<String, dynamic> badge) {
    final bool unlocked = badge['unlocked'] as bool;
    final color = Color(badge['color'] as int);

    return Container(
      decoration: BoxDecoration(
        color: unlocked ? AppColors.bgSurface : AppColors.bgSurface.withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: unlocked
            ? Border.all(color: color.withOpacity(0.5), width: 2)
            : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: unlocked
                  ? color.withOpacity(0.2)
                  : AppColors.bgSurfaceLight.withOpacity(0.3),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              _getBadgeIcon(badge['icon'] as String),
              color: unlocked ? color : AppColors.textSecondary.withOpacity(0.3),
              size: 28,
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              badge['name'] as String,
              style: TextStyle(
                color: unlocked ? AppColors.textPrimary : AppColors.textSecondary.withOpacity(0.5),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (!unlocked)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Icon(
                Icons.lock_outline,
                color: AppColors.textSecondary.withOpacity(0.3),
                size: 14,
              ),
            ),
        ],
      ),
    );
  }

  IconData _getBadgeIcon(String icon) {
    switch (icon) {
      case 'menu_book': return Icons.menu_book;
      case 'emoji_events': return Icons.emoji_events;
      case 'local_library': return Icons.local_library;
      case 'local_fire_department': return Icons.local_fire_department;
      case 'military_tech': return Icons.military_tech;
      case 'group_add': return Icons.group_add;
      default: return Icons.star;
    }
  }
}
