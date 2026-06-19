import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final activityProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final user = ref.watch(currentUserProvider).value;
  if (user == null) return [];

  final client = Supabase.instance.client;
  final activities = <Map<String, dynamic>>[];

  try {
    final quizResults = await client
        .from('quiz_results')
        .select('difficulty, correct_answers, total_questions, stars_earned, completed_at')
        .eq('user_id', user.id)
        .order('completed_at', ascending: false)
        .limit(10);

    for (final q in quizResults as List<dynamic>) {
      activities.add({
        'type': 'quiz',
        'title': 'Quiz ${q['difficulty']}',
        'subtitle': '${q['correct_answers']}/${q['total_questions']} correct • +${q['stars_earned']} ★',
        'date': q['completed_at'],
        'icon': Icons.quiz,
        'color': AppColors.info,
      });
    }
  } catch (_) {}

  try {
    final purchases = await client
        .from('purchases')
        .select('stars_spent, purchased_at, books(title)')
        .eq('user_id', user.id)
        .order('purchased_at', ascending: false)
        .limit(10);

    for (final p in purchases as List<dynamic>) {
      final bookTitle = (p['books'] as Map<String, dynamic>?)?['title'] ?? 'Livre';
      activities.add({
        'type': 'purchase',
        'title': 'Achat: $bookTitle',
        'subtitle': '-${p['stars_spent']} ★',
        'date': p['purchased_at'],
        'icon': Icons.shopping_bag,
        'color': AppColors.crimson,
      });
    }
  } catch (_) {}

  activities.sort((a, b) {
    final dateA = DateTime.tryParse(a['date'] ?? '') ?? DateTime(2000);
    final dateB = DateTime.tryParse(b['date'] ?? '') ?? DateTime(2000);
    return dateB.compareTo(dateA);
  });

  return activities;
});

class ActivityScreen extends ConsumerWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activitiesAsync = ref.watch(activityProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
        title: const Text('Activité récente'),
        centerTitle: true,
      ),
      body: activitiesAsync.when(
        data: (activities) {
          if (activities.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history, size: 64, color: AppColors.textSecondary.withOpacity(0.3)),
                  const SizedBox(height: 16),
                  Text('Aucune activité', style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 8),
                  Text('Complétez des quiz ou achetez des livres', style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: activities.length,
            itemBuilder: (context, index) {
              final activity = activities[index];
              return _buildActivityCard(context, activity);
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
        error: (_, __) => const Center(child: Text('Erreur de chargement')),
      ),
    );
  }

  Widget _buildActivityCard(BuildContext context, Map<String, dynamic> activity) {
    final date = DateTime.tryParse(activity['date'] ?? '');
    final timeAgo = date != null ? _formatTimeAgo(date) : '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: (activity['color'] as Color).withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(activity['icon'] as IconData, color: activity['color'] as Color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(activity['title'] ?? '', style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 2),
                Text(activity['subtitle'] ?? '', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          Text(timeAgo, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
        ],
      ),
    );
  }

  String _formatTimeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes}m';
    if (diff.inHours < 24) return 'il y a ${diff.inHours}h';
    if (diff.inDays < 7) return 'il y a ${diff.inDays}j';
    return '${date.day}/${date.month}';
  }
}
