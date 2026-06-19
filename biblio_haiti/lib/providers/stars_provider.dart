import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/quiz_model.dart';
import 'auth_provider.dart';

final dailyTasksProvider = FutureProvider<List<DailyTask>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  final user = ref.watch(currentUserProvider).value;

  if (user == null) return _getDefaultTasks();

  try {
    final today = DateTime.now();
    final todayStr = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    final response = await client
        .from('daily_tasks')
        .select()
        .eq('user_id', user.id)
        .eq('date', todayStr);

    if (response.isEmpty) return _getDefaultTasks();

    return (response as List<dynamic>)
        .map((json) => DailyTask.fromJson(json as Map<String, dynamic>))
        .toList();
  } catch (_) {
    return _getDefaultTasks();
  }
});

List<DailyTask> _getDefaultTasks() {
  return [
    DailyTask(
      id: 'daily_quiz',
      title: 'Quiz du jour',
      description: 'Complétez un quiz aujourd\'hui',
      starsReward: 50,
      taskType: 'quiz',
    ),
    DailyTask(
      id: 'read_pages',
      title: 'Lire 20 pages',
      description: 'Lisez au moins 20 pages',
      starsReward: 20,
      taskType: 'read',
      targetValue: 20,
    ),
    DailyTask(
      id: 'daily_login',
      title: 'Connexion quotidienne',
      description: 'Connectez-vous aujourd\'hui',
      starsReward: 10,
      taskType: 'login',
    ),
    DailyTask(
      id: 'watch_ad',
      title: 'Regarder une pub',
      description: 'Regardez une publicité',
      starsReward: 15,
      taskType: 'ad',
    ),
    DailyTask(
      id: 'invite_friend',
      title: 'Inviter un ami',
      description: 'Invitez un ami à rejoindre',
      starsReward: 50,
      taskType: 'invite',
    ),
  ];
}

final leaderboardProvider = FutureProvider.family<List<Map<String, dynamic>>, String>((ref, type) async {
  final client = ref.watch(supabaseClientProvider);
  try {
    final response = await client
        .from('leaderboard_$type')
        .select()
        .limit(50);
    return (response as List<dynamic>).cast<Map<String, dynamic>>();
  } catch (_) {
    return [];
  }
});

final badgesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  final user = ref.watch(currentUserProvider).value;

  if (user == null) return [];

  try {
    final response = await client
        .from('user_badges')
        .select('*, badges(*)')
        .eq('user_id', user.id);
    return (response as List<dynamic>).cast<Map<String, dynamic>>();
  } catch (_) {
    return [];
  }
});

final userStatisticsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  final user = ref.watch(currentUserProvider).value;

  if (user == null) return {};

  try {
    final booksRead = await client
        .from('user_books')
        .select()
        .eq('user_id', user.id)
        .eq('is_completed', true)
        .count();

    final totalPages = await client.rpc(
      'get_total_pages_read',
      params: {'p_user_id': user.id},
    );

    final weeklyActivity = await client
        .from('reading_activity')
        .select()
        .eq('user_id', user.id)
        .gte('date', DateTime.now().subtract(const Duration(days: 7)).toIso8601String())
        .order('date');

    return {
      'books_read': booksRead,
      'total_pages': totalPages ?? 0,
      'weekly_activity': weeklyActivity,
      'stars': user.stars,
      'quizzes_taken': user.quizzesTaken,
      'current_streak': user.currentStreak,
    };
  } catch (e) {
    return {
      'books_read': user.booksCompleted,
      'total_pages': user.totalPagesRead,
      'weekly_activity': [],
      'stars': user.stars,
      'quizzes_taken': user.quizzesTaken,
      'current_streak': user.currentStreak,
    };
  }
});
