import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../providers/quiz_provider.dart';
import '../../models/quiz_model.dart';

class QuizCategoriesScreen extends ConsumerWidget {
  const QuizCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quizzesAsync = ref.watch(quizzesProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
        title: const Text('Quiz'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.gold.withOpacity(0.2),
                    AppColors.crimson.withOpacity(0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.gold.withOpacity(0.3), width: 1),
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: AppColors.gradientGold,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.lightbulb, color: AppColors.bgBase, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Gagnez des stars', style: Theme.of(context).textTheme.headlineSmall),
                        const SizedBox(height: 4),
                        Text(
                          'Passez les quiz pour gagner des récompenses !',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text('Quiz disponibles', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            Expanded(
              child: quizzesAsync.when(
                data: (quizzes) {
                  if (quizzes.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.quiz_outlined, size: 64, color: AppColors.textSecondary.withOpacity(0.3)),
                          const SizedBox(height: 16),
                          Text('Aucun quiz disponible', style: Theme.of(context).textTheme.bodyLarge),
                          const SizedBox(height: 8),
                          Text('Les quiz apparaîtront ici une fois créés', style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    );
                  }
                  return ListView.builder(
                    itemCount: quizzes.length,
                    itemBuilder: (context, index) {
                      final quiz = quizzes[index];
                      return _buildQuizCard(context, quiz);
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
                error: (_, __) => const Center(child: Text('Erreur de chargement')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuizCard(BuildContext context, Quiz quiz) {
    final color = _getDifficultyColor(quiz.difficulty);

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        context.push('/quiz/${quiz.id}');
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3), width: 1),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(_getDifficultyIcon(quiz.difficulty), color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(quiz.title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 16)),
                  if (quiz.description != null && quiz.description!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      quiz.description!,
                      style: Theme.of(context).textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _tag('${quiz.questionCount} questions', AppColors.textSecondary),
                      const SizedBox(width: 8),
                      _tag('${quiz.starsReward} ★', AppColors.gold),
                      const SizedBox(width: 8),
                      _tag(_getDifficultyName(quiz.difficulty), color),
                    ],
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: AppColors.textSecondary.withOpacity(0.5)),
          ],
        ),
      ),
    );
  }

  Widget _tag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(text, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty) {
      case 'facile': return const Color(0xFF10B981);
      case 'moyen': return const Color(0xFFF59E0B);
      case 'difficile': return const Color(0xFFEF4444);
      case 'special': return const Color(0xFF8B5CF6);
      default: return AppColors.gold;
    }
  }

  String _getDifficultyName(String difficulty) {
    switch (difficulty) {
      case 'facile': return 'Facile';
      case 'moyen': return 'Moyen';
      case 'difficile': return 'Difficile';
      case 'special': return 'Spécial';
      default: return difficulty;
    }
  }

  IconData _getDifficultyIcon(String difficulty) {
    switch (difficulty) {
      case 'facile': return Icons.sentiment_satisfied_outlined;
      case 'moyen': return Icons.sentiment_neutral_outlined;
      case 'difficile': return Icons.sentiment_dissatisfied_outlined;
      case 'special': return Icons.military_tech_outlined;
      default: return Icons.quiz_outlined;
    }
  }
}
