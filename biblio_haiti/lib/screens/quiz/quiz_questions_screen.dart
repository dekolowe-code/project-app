import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../models/quiz_model.dart';
import '../../providers/quiz_provider.dart';
import '../../providers/auth_provider.dart';

class QuizQuestionsScreen extends ConsumerStatefulWidget {
  final String quizId;

  const QuizQuestionsScreen({super.key, required this.quizId});

  @override
  ConsumerState<QuizQuestionsScreen> createState() => _QuizQuestionsScreenState();
}

class _QuizQuestionsScreenState extends ConsumerState<QuizQuestionsScreen> {
  Timer? _timer;
  int _timeRemaining = 15;
  bool _isEmpty = false;
  int _quizStarsReward = 25;
  String _quizTitle = 'Quiz';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadQuestions();
    });
  }

  Future<void> _loadQuestions() async {
    final client = ref.read(supabaseClientProvider);

    final quizData = await client.from('quizzes').select().eq('id', widget.quizId).maybeSingle();
    if (quizData == null) {
      if (mounted) setState(() => _isEmpty = true);
      return;
    }

    _quizStarsReward = quizData['stars_reward'] as int? ?? 25;
    _quizTitle = quizData['title'] as String? ?? 'Quiz';

    final response = await client
        .from('quiz_questions')
        .select()
        .eq('quiz_id', widget.quizId);

    final questions = (response as List<dynamic>)
        .map((json) => QuizQuestion.fromJson(json as Map<String, dynamic>))
        .toList();

    if (questions.isEmpty) {
      if (mounted) {
        setState(() => _isEmpty = true);
      }
      return;
    }

    questions.shuffle();
    ref.read(quizStateProvider.notifier).initializeQuestions(questions, starsReward: _quizStarsReward);
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timeRemaining = 15;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeRemaining > 0) {
        setState(() {
          _timeRemaining--;
        });
      } else {
        _timer?.cancel();
        _handleTimeUp();
      }
    });
  }

  void _handleTimeUp() {
    final quizState = ref.read(quizStateProvider);
    if (!quizState.isAnswered) {
      ref.read(quizStateProvider.notifier).selectAnswer(-1);
    }
  }

  void _handleAnswer(int index) {
    _timer?.cancel();
    HapticFeedback.mediumImpact();
    ref.read(quizStateProvider.notifier).selectAnswer(index);
  }

  void _nextQuestion() {
    ref.read(quizStateProvider.notifier).nextQuestion();
    _startTimer();
  }

  Future<void> _finishQuiz() async {
    final notifier = ref.read(quizStateProvider.notifier);
    final result = await notifier.completeQuiz();

    if (!mounted) return;

    if (result['alreadyPassed'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Quiz déjà réussi ! Aucune étoile gagnée cette fois.'),
          backgroundColor: AppColors.info,
        ),
      );
    } else if (result['starsAwarded'] as int > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('+${result['starsAwarded']} étoiles gagnées !'),
          backgroundColor: AppColors.success,
        ),
      );
    }

    final quizState = ref.read(quizStateProvider);
    context.go('/quiz/result', extra: {
      'score': quizState.score,
      'totalQuestions': quizState.questions.length,
      'correctAnswers': quizState.correctAnswers,
      'starsEarned': quizState.starsEarned,
      'alreadyPassed': result['alreadyPassed'],
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final quizState = ref.watch(quizStateProvider);
    final currentQuestion = quizState.currentQuestion;

    if (_isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.bgBase,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.go('/quiz'),
          ),
          title: const Text('Quiz'),
          centerTitle: true,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.quiz_outlined, size: 80, color: AppColors.textSecondary.withOpacity(0.3)),
              const SizedBox(height: 24),
              Text('Aucune question disponible', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(
                'Aucune question n\'est disponible pour cette difficulté.\nRevenez plus tard ou essayez une autre difficulté.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () => context.go('/quiz'),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold),
                child: const Text('Retour aux quiz', style: TextStyle(color: AppColors.bgBase)),
              ),
            ],
          ),
        ),
      );
    }

    if (currentQuestion == null || quizState.isCompleted) {
      return const Scaffold(
        backgroundColor: AppColors.bgBase,
        body: Center(child: CircularProgressIndicator(color: AppColors.gold)),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => showDialog(
            context: context,
            builder: (context) => AlertDialog(
              backgroundColor: AppColors.bgSurface,
              title: const Text('Quitter le quiz ?'),
              content: const Text('Votre progression sera perdue.'),
              actions: [
                TextButton(
                  onPressed: () => context.pop(),
                  child: const Text('Annuler'),
                ),
                ElevatedButton(
                  onPressed: () {
                    ref.read(quizStateProvider.notifier).reset();
                    context.go('/home');
                  },
                  child: const Text('Quitter'),
                ),
              ],
            ),
          ),
        ),
        title: Text('Question ${quizState.currentQuestionIndex + 1}/${quizState.questions.length}'),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _timeRemaining <= 5 ? AppColors.error.withOpacity(0.2) : AppColors.bgSurface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '00:${_timeRemaining.toString().padLeft(2, '0')}',
                  style: TextStyle(
                    color: _timeRemaining <= 5 ? AppColors.error : AppColors.gold,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: (quizState.currentQuestionIndex + 1) / quizState.questions.length,
                backgroundColor: AppColors.bgSurface,
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.gold),
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              currentQuestion.question,
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontSize: 22,
                  ),
            ),
            const SizedBox(height: 32),
            Expanded(
              child: ListView.builder(
                itemCount: currentQuestion.options.length,
                itemBuilder: (context, index) {
                  return _buildOptionCard(context, currentQuestion, index, quizState);
                },
              ),
            ),
            if (quizState.isAnswered) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: quizState.isCorrect ? AppColors.success.withOpacity(0.15) : AppColors.error.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      quizState.isCorrect ? Icons.check_circle : Icons.cancel,
                      color: quizState.isCorrect ? AppColors.success : AppColors.error,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      quizState.isCorrect
                          ? '+${quizState.starsEarned} étoiles'
                          : 'Pas d\'étoiles',
                      style: TextStyle(
                        color: quizState.isCorrect ? AppColors.success : AppColors.error,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: quizState.currentQuestionIndex < quizState.questions.length - 1
                      ? _nextQuestion
                      : _finishQuiz,
                  child: Text(
                    quizState.currentQuestionIndex < quizState.questions.length - 1
                        ? 'Suivant'
                        : 'Voir les résultats',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOptionCard(BuildContext context, QuizQuestion question, int index, QuizState quizState) {
    final isSelected = quizState.selectedAnswer == index;
    final isCorrect = index == question.correctIndex;
    final isAnswered = quizState.isAnswered;

    Color borderColor = AppColors.bgSurfaceLight;
    Color bgColor = AppColors.bgSurface;
    IconData? trailingIcon;
    Color? iconColor;

    if (isAnswered) {
      if (isCorrect) {
        borderColor = AppColors.success;
        bgColor = AppColors.success.withOpacity(0.1);
        trailingIcon = Icons.check_circle;
        iconColor = AppColors.success;
      } else if (isSelected && !isCorrect) {
        borderColor = AppColors.error;
        bgColor = AppColors.error.withOpacity(0.1);
        trailingIcon = Icons.cancel;
        iconColor = AppColors.error;
      }
    } else if (isSelected) {
      borderColor = AppColors.gold;
      bgColor = AppColors.gold.withOpacity(0.1);
    }

    return GestureDetector(
      onTap: isAnswered ? null : () => _handleAnswer(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: borderColor,
            width: isAnswered && (isCorrect || isSelected) ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isAnswered && (isCorrect || isSelected)
                    ? (isCorrect ? AppColors.success : AppColors.error).withOpacity(0.2)
                    : AppColors.bgBase,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(
                  String.fromCharCode(65 + index),
                  style: TextStyle(
                    color: isAnswered && (isCorrect || isSelected)
                        ? (isCorrect ? AppColors.success : AppColors.error)
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                question.options[index],
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.textPrimary,
                    ),
              ),
            ),
            if (trailingIcon != null)
              Icon(trailingIcon, color: iconColor, size: 24),
          ],
        ),
      ),
    );
  }
}
