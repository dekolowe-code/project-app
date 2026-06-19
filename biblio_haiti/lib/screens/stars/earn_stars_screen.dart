import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/star_counter.dart';

class EarnStarsScreen extends ConsumerWidget {
  const EarnStarsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
        title: const Text('Gagner des stars'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppColors.gradientGold,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.star,
                  color: AppColors.bgBase,
                  size: 40,
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Vos étoiles',
                      style: TextStyle(
                        color: AppColors.bgBase,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${user.value?.stars ?? 1250}',
                      style: const TextStyle(
                        color: AppColors.bgBase,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: () => context.push('/shop'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.bgBase,
                    foregroundColor: AppColors.gold,
                  ),
                  child: const Text('Acheter'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Tâches quotidiennes',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          ...AppConstants.dailyTasks.map((task) => _buildTaskCard(context, task)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.bgSurface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Les stars vous permettent de débloquer des livres premium et bien plus encore !',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskCard(BuildContext context, Map<String, dynamic> task) {
    final bool hasProgress = task['progress'] != null;
    final double progressPercent = hasProgress
        ? (task['progress'] as int) / (task['target'] as int)
        : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.gold.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _getTaskIcon(task['id'] as String),
              color: AppColors.gold,
              size: 22,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task['title'] as String,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 4),
                if (hasProgress) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progressPercent,
                      backgroundColor: AppColors.bgBase,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.gold),
                      minHeight: 4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${task['progress']}/${task['target']}',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ] else ...[
                  Text(
                    '+${task['stars']} étoiles',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.gold,
                        ),
                  ),
                ],
              ],
            ),
          ),
          if (task['action'] != null)
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                if (task['id'] == 'watch_ad') {
                  context.push('/watch-ad');
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  gradient: AppColors.gradientGold,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  task['action'] as String,
                  style: const TextStyle(
                    color: AppColors.bgBase,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  IconData _getTaskIcon(String taskId) {
    switch (taskId) {
      case 'daily_quiz': return Icons.quiz_outlined;
      case 'read_pages': return Icons.menu_book_outlined;
      case 'daily_login': return Icons.login_outlined;
      case 'watch_ad': return Icons.play_circle_outline;
      case 'invite_friend': return Icons.person_add_outlined;
      default: return Icons.star_outline;
    }
  }
}
