import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';

class QuizResultScreen extends StatefulWidget {
  final int score;
  final int totalQuestions;
  final int correctAnswers;
  final int starsEarned;

  const QuizResultScreen({
    super.key,
    required this.score,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.starsEarned,
  });

  @override
  State<QuizResultScreen> createState() => _QuizResultScreenState();
}

class _QuizResultScreenState extends State<QuizResultScreen> {
  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 5));
    if (widget.correctAnswers >= widget.totalQuestions * 0.6) {
      Future.delayed(const Duration(milliseconds: 500), () {
        _confettiController.play();
      });
    }
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final percentage = widget.totalQuestions > 0
        ? (widget.correctAnswers / widget.totalQuestions) * 100
        : 0;
    final isPassed = percentage >= 60;

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      body: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      gradient: isPassed
                          ? AppColors.gradientGold
                          : LinearGradient(
                              colors: [
                                AppColors.textSecondary.withOpacity(0.5),
                                AppColors.textSecondary.withOpacity(0.2),
                              ],
                            ),
                      borderRadius: BorderRadius.circular(40),
                      boxShadow: isPassed
                          ? [
                              BoxShadow(
                                color: AppColors.gold.withOpacity(0.4),
                                blurRadius: 30,
                                spreadRadius: 5,
                              ),
                            ]
                          : null,
                    ),
                    child: Icon(
                      isPassed ? Icons.emoji_events : Icons.sentiment_dissatisfied,
                      size: 56,
                      color: isPassed ? AppColors.bgBase : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    isPassed ? 'Félicitations !' : 'Quiz terminé',
                    style: Theme.of(context).textTheme.displayMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.starsEarned > 0
                        ? 'Vous avez gagné ${widget.starsEarned} étoiles'
                        : isPassed
                            ? 'Vous avez déjà complété ce quiz'
                            : 'Obtenez au moins 60% pour gagner des étoiles',
                    style: Theme.of(context).textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 48),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildStatCard(
                        context,
                        'Bonne réponse',
                        '${widget.correctAnswers}/${widget.totalQuestions}',
                        Icons.check_circle,
                        AppColors.success,
                      ),
                      _buildStatCard(
                        context,
                        'Score',
                        '${percentage.round()}%',
                        Icons.trending_up,
                        AppColors.info,
                      ),
                    ],
                  ),
                  if (isPassed && widget.starsEarned > 0) ...[
                    const SizedBox(height: 32),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      decoration: BoxDecoration(
                        gradient: AppColors.gradientGold,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star, color: AppColors.bgBase),
                          const SizedBox(width: 8),
                          Text(
                            '+${widget.starsEarned}',
                            style: const TextStyle(
                              color: AppColors.bgBase,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () => context.go('/home'),
                      child: const Text('Continuer'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton(
                      onPressed: () {
                        context.go('/quiz');
                      },
                      child: const Text('Rejouer'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              particleDrag: 0.05,
              emissionFrequency: 0.05,
              numberOfParticles: 50,
              gravity: 0.2,
              colors: const [
                AppColors.gold,
                AppColors.goldLight,
                Colors.white,
                AppColors.crimson,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(BuildContext context, String label, String value, IconData icon, Color color) {
    return Container(
      width: 140,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 12),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
