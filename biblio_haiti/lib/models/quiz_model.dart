class Quiz {
  final String id;
  final String title;
  final String? description;
  final String difficulty;
  final int starsReward;
  final int questionCount;
  final bool isActive;

  Quiz({
    required this.id,
    required this.title,
    this.description,
    required this.difficulty,
    required this.starsReward,
    this.questionCount = 0,
    this.isActive = true,
  });

  factory Quiz.fromJson(Map<String, dynamic> json) {
    return Quiz(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      difficulty: json['difficulty'] as String,
      starsReward: json['stars_reward'] as int? ?? 25,
      questionCount: json['question_count'] as int? ?? 0,
      isActive: json['is_active'] as bool? ?? true,
    );
  }
}

class QuizQuestion {
  final String id;
  final String question;
  final List<String> options;
  final int correctIndex;
  final String category;
  final String difficulty;
  final String? explanation;
  final int points;
  final String? quizId;

  QuizQuestion({
    required this.id,
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.category,
    required this.difficulty,
    this.explanation,
    this.points = 10,
    this.quizId,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    return QuizQuestion(
      id: json['id'] as String,
      question: json['question'] as String,
      options: (json['options'] as List<dynamic>).cast<String>(),
      correctIndex: json['correct_index'] as int,
      category: json['category'] as String,
      difficulty: json['difficulty'] as String,
      explanation: json['explanation'] as String?,
      points: json['points'] as int? ?? 10,
      quizId: json['quiz_id'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'question': question,
      'options': options,
      'correct_index': correctIndex,
      'category': category,
      'difficulty': difficulty,
      'explanation': explanation,
      'points': points,
    };
  }
}

class QuizResult {
  final String id;
  final String userId;
  final String difficulty;
  final int score;
  final int totalQuestions;
  final int correctAnswers;
  final int starsEarned;
  final int completionTime;
  final DateTime completedAt;

  QuizResult({
    required this.id,
    required this.userId,
    required this.difficulty,
    required this.score,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.starsEarned,
    required this.completionTime,
    required this.completedAt,
  });

  double get percentage => totalQuestions > 0 ? (correctAnswers / totalQuestions) * 100 : 0;
  bool get passed => percentage >= 60;

  factory QuizResult.fromJson(Map<String, dynamic> json) {
    return QuizResult(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      difficulty: json['difficulty'] as String,
      score: json['score'] as int,
      totalQuestions: json['total_questions'] as int,
      correctAnswers: json['correct_answers'] as int,
      starsEarned: json['stars_earned'] as int,
      completionTime: json['completion_time'] as int,
      completedAt: DateTime.parse(json['completed_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'difficulty': difficulty,
      'score': score,
      'total_questions': totalQuestions,
      'correct_answers': correctAnswers,
      'stars_earned': starsEarned,
      'completion_time': completionTime,
      'completed_at': completedAt.toIso8601String(),
    };
  }
}

class Badge {
  final String id;
  final String name;
  final String description;
  final String iconName;
  final int color;
  final String requirement;
  final int requirementValue;
  final DateTime? unlockedAt;

  Badge({
    required this.id,
    required this.name,
    required this.description,
    required this.iconName,
    required this.color,
    required this.requirement,
    required this.requirementValue,
    this.unlockedAt,
  });

  bool get isUnlocked => unlockedAt != null;

  factory Badge.fromJson(Map<String, dynamic> json) {
    return Badge(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      iconName: json['icon_name'] as String,
      color: json['color'] as int,
      requirement: json['requirement'] as String,
      requirementValue: json['requirement_value'] as int,
      unlockedAt: json['unlocked_at'] != null
          ? DateTime.parse(json['unlocked_at'] as String)
          : null,
    );
  }
}

class DailyTask {
  final String id;
  final String title;
  final String description;
  final int starsReward;
  final String taskType;
  final int? targetValue;
  final int currentValue;
  final bool completed;
  final DateTime? completedAt;

  DailyTask({
    required this.id,
    required this.title,
    required this.description,
    required this.starsReward,
    required this.taskType,
    this.targetValue,
    this.currentValue = 0,
    this.completed = false,
    this.completedAt,
  });

  double get progressPercent => targetValue != null && targetValue! > 0
      ? (currentValue / targetValue!).clamp(0.0, 1.0)
      : completed ? 1.0 : 0.0;

  factory DailyTask.fromJson(Map<String, dynamic> json) {
    return DailyTask(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      starsReward: json['stars_reward'] as int,
      taskType: json['task_type'] as String,
      targetValue: json['target_value'] as int?,
      currentValue: json['current_value'] as int? ?? 0,
      completed: json['completed'] as bool? ?? false,
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'] as String)
          : null,
    );
  }
}
