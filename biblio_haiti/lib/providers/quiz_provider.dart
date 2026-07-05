import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/quiz_model.dart';
import 'auth_provider.dart';

final quizzesProvider = FutureProvider<List<Quiz>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  try {
    final response = await client
        .from('quizzes')
        .select()
        .eq('is_active', true)
        .order('created_at', ascending: false);
    return (response as List<dynamic>)
        .map((json) => Quiz.fromJson(json as Map<String, dynamic>))
        .toList();
  } catch (_) {
    return [];
  }
});

final quizQuestionsProvider = FutureProvider.family<List<QuizQuestion>, String>((ref, quizId) async {
  final client = ref.watch(supabaseClientProvider);
  try {
    final response = await client
        .from('quiz_questions')
        .select()
        .eq('quiz_id', quizId)
        .order('created_at');
    return (response as List<dynamic>)
        .map((json) => QuizQuestion.fromJson(json as Map<String, dynamic>))
        .toList();
  } catch (_) {
    return [];
  }
});

final quizStateProvider = StateNotifierProvider<QuizStateNotifier, QuizState>((ref) {
  return QuizStateNotifier(ref);
});

class QuizState {
  final List<QuizQuestion> questions;
  final int currentQuestionIndex;
  final List<int?> userAnswers;
  final bool isAnswered;
  final int? selectedAnswer;
  final bool isCorrect;
  final int score;
  final int timeRemaining;
  final bool isCompleted;
  final DateTime startTime;
  final int quizStarsReward;

  QuizState({
    this.questions = const [],
    this.currentQuestionIndex = 0,
    this.userAnswers = const [],
    this.isAnswered = false,
    this.selectedAnswer,
    this.isCorrect = false,
    this.score = 0,
    this.timeRemaining = 15,
    this.isCompleted = false,
    required this.startTime,
    this.quizStarsReward = 25,
  });

  QuizQuestion? get currentQuestion =>
      currentQuestionIndex < questions.length ? questions[currentQuestionIndex] : null;

  int get correctAnswers {
    int count = 0;
    for (int i = 0; i < questions.length && i < userAnswers.length; i++) {
      if (userAnswers[i] == questions[i].correctIndex) count++;
    }
    return count;
  }

  int get starsEarned {
    final correct = correctAnswers;
    final total = questions.length;
    if (total == 0) return 0;

    final percentage = correct / total;
    if (percentage < 0.6) return 0;

    return quizStarsReward;
  }

  QuizState copyWith({
    List<QuizQuestion>? questions,
    int? currentQuestionIndex,
    List<int?>? userAnswers,
    bool? isAnswered,
    int? selectedAnswer,
    bool? isCorrect,
    int? score,
    int? timeRemaining,
    bool? isCompleted,
    DateTime? startTime,
    int? quizStarsReward,
  }) {
    return QuizState(
      questions: questions ?? this.questions,
      currentQuestionIndex: currentQuestionIndex ?? this.currentQuestionIndex,
      userAnswers: userAnswers ?? this.userAnswers,
      isAnswered: isAnswered ?? this.isAnswered,
      selectedAnswer: selectedAnswer ?? this.selectedAnswer,
      isCorrect: isCorrect ?? this.isCorrect,
      score: score ?? this.score,
      timeRemaining: timeRemaining ?? this.timeRemaining,
      isCompleted: isCompleted ?? this.isCompleted,
      startTime: startTime ?? this.startTime,
      quizStarsReward: quizStarsReward ?? this.quizStarsReward,
    );
  }
}

class QuizStateNotifier extends StateNotifier<QuizState> {
  final Ref _ref;

  QuizStateNotifier(this._ref) : super(QuizState(startTime: DateTime.now()));

  void initializeQuestions(List<QuizQuestion> questions, {int starsReward = 25}) {
    state = QuizState(
      questions: questions,
      userAnswers: List.filled(questions.length, null),
      startTime: DateTime.now(),
      quizStarsReward: starsReward,
    );
  }

  void selectAnswer(int answerIndex) {
    if (state.isAnswered) return;

    final currentQuestion = state.currentQuestion;
    if (currentQuestion == null) return;

    final isCorrect = answerIndex == currentQuestion.correctIndex;
    final newAnswers = List<int?>.from(state.userAnswers);
    newAnswers[state.currentQuestionIndex] = answerIndex;

    state = state.copyWith(
      isAnswered: true,
      selectedAnswer: answerIndex,
      isCorrect: isCorrect,
      score: isCorrect ? state.score + currentQuestion.points : state.score,
      userAnswers: newAnswers,
    );
  }

  void nextQuestion() {
    if (state.currentQuestionIndex < state.questions.length - 1) {
      state = state.copyWith(
        currentQuestionIndex: state.currentQuestionIndex + 1,
        isAnswered: false,
        selectedAnswer: null,
        isCorrect: false,
        timeRemaining: 15,
      );
    }
  }

  void updateTime(int remaining) {
    state = state.copyWith(timeRemaining: remaining);
  }

  Future<Map<String, dynamic>> completeQuiz() async {
    state = state.copyWith(isCompleted: true);
    return _saveResult();
  }

  Future<Map<String, dynamic>> _saveResult() async {
    final user = _ref.read(currentUserProvider).value;
    if (user == null) return {'success': false, 'starsAwarded': 0};

    final client = _ref.read(supabaseClientProvider);
    final now = DateTime.now();
    final duration = now.difference(state.startTime).inSeconds;
    final difficulty = state.questions.isNotEmpty ? state.questions.first.difficulty : 'facile';

    try {
      final existingResults = await client
          .from('quiz_results')
          .select('id')
          .eq('user_id', user.id)
          .eq('difficulty', difficulty)
          .gte('correct_answers', (state.questions.length * 0.6).ceil())
          .limit(1);

      final alreadyPassed = (existingResults as List).isNotEmpty;
      final starsToAward = alreadyPassed ? 0 : state.starsEarned;

      await client.from('quiz_results').insert({
        'user_id': user.id,
        'difficulty': difficulty,
        'score': state.score,
        'total_questions': state.questions.length,
        'correct_answers': state.correctAnswers,
        'stars_earned': starsToAward,
        'completion_time': duration,
        'completed_at': now.toIso8601String(),
      });

      if (starsToAward > 0) {
        await _ref.read(currentUserProvider.notifier).addStars(starsToAward);
      }

      final passed = state.correctAnswers >= (state.questions.length * 0.6).ceil();
      await _ref.read(currentUserProvider.notifier).updateProfile({
        if (passed) 'quizzes_won': user.quizzesWon + 1,
        'quizzes_taken': user.quizzesTaken + 1,
      });

      return {
        'success': true,
        'alreadyPassed': alreadyPassed,
        'starsAwarded': starsToAward,
        'passed': passed,
      };
    } catch (e) {
      debugPrint('Error saving quiz result: $e');
      return {'success': false, 'starsAwarded': 0, 'error': e.toString()};
    }
  }

  void reset() {
    state = QuizState(startTime: DateTime.now());
  }
}
