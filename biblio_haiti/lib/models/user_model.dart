class UserProfile {
  final String id;
  final String email;
  final String displayName;
  final String? avatarUrl;
  final int stars;
  final int totalPagesRead;
  final int booksCompleted;
  final int quizzesTaken;
  final int quizzesWon;
  final int currentStreak;
  final int longestStreak;
  final DateTime? lastLoginDate;
  final int pagesReadToday;
  final DateTime? lastReadDate;
  final DateTime createdAt;
  final List<String> unlockedBadgeIds;
  final List<String> favoriteBookIds;
  final Map<String, dynamic> preferences;

  UserProfile({
    required this.id,
    required this.email,
    required this.displayName,
    this.avatarUrl,
    this.stars = 0,
    this.totalPagesRead = 0,
    this.booksCompleted = 0,
    this.quizzesTaken = 0,
    this.quizzesWon = 0,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.lastLoginDate,
    this.pagesReadToday = 0,
    this.lastReadDate,
    required this.createdAt,
    this.unlockedBadgeIds = const [],
    this.favoriteBookIds = const [],
    this.preferences = const {},
  });

  UserProfile copyWith({
    String? id,
    String? email,
    String? displayName,
    String? avatarUrl,
    int? stars,
    int? totalPagesRead,
    int? booksCompleted,
    int? quizzesTaken,
    int? quizzesWon,
    int? currentStreak,
    int? longestStreak,
    DateTime? lastLoginDate,
    int? pagesReadToday,
    DateTime? lastReadDate,
    DateTime? createdAt,
    List<String>? unlockedBadgeIds,
    List<String>? favoriteBookIds,
    Map<String, dynamic>? preferences,
  }) {
    return UserProfile(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      stars: stars ?? this.stars,
      totalPagesRead: totalPagesRead ?? this.totalPagesRead,
      booksCompleted: booksCompleted ?? this.booksCompleted,
      quizzesTaken: quizzesTaken ?? this.quizzesTaken,
      quizzesWon: quizzesWon ?? this.quizzesWon,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      lastLoginDate: lastLoginDate ?? this.lastLoginDate,
      pagesReadToday: pagesReadToday ?? this.pagesReadToday,
      lastReadDate: lastReadDate ?? this.lastReadDate,
      createdAt: createdAt ?? this.createdAt,
      unlockedBadgeIds: unlockedBadgeIds ?? this.unlockedBadgeIds,
      favoriteBookIds: favoriteBookIds ?? this.favoriteBookIds,
      preferences: preferences ?? this.preferences,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'display_name': displayName,
      'avatar_url': avatarUrl,
      'stars': stars,
      'total_pages_read': totalPagesRead,
      'books_completed': booksCompleted,
      'quizzes_taken': quizzesTaken,
      'quizzes_won': quizzesWon,
      'current_streak': currentStreak,
      'longest_streak': longestStreak,
      'last_login_date': lastLoginDate?.toIso8601String(),
      'pages_read_today': pagesReadToday,
      'last_read_date': lastReadDate?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'unlocked_badge_ids': unlockedBadgeIds,
      'favorite_book_ids': favoriteBookIds,
      'preferences': preferences,
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      email: json['email'] as String,
      displayName: json['display_name'] as String,
      avatarUrl: json['avatar_url'] as String?,
      stars: json['stars'] as int? ?? 0,
      totalPagesRead: json['total_pages_read'] as int? ?? 0,
      booksCompleted: json['books_completed'] as int? ?? 0,
      quizzesTaken: json['quizzes_taken'] as int? ?? 0,
      quizzesWon: json['quizzes_won'] as int? ?? 0,
      currentStreak: json['current_streak'] as int? ?? 0,
      longestStreak: json['longest_streak'] as int? ?? 0,
      lastLoginDate: json['last_login_date'] != null
          ? DateTime.tryParse(json['last_login_date'] as String)
          : null,
      pagesReadToday: json['pages_read_today'] as int? ?? 0,
      lastReadDate: json['last_read_date'] != null
          ? DateTime.tryParse(json['last_read_date'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
      unlockedBadgeIds: (json['unlocked_badge_ids'] as List<dynamic>?)
              ?.cast<String>() ??
          const [],
      favoriteBookIds: (json['favorite_book_ids'] as List<dynamic>?)
              ?.cast<String>() ??
          const [],
      preferences: (json['preferences'] as Map<String, dynamic>?) ?? const {},
    );
  }
}

class LeaderboardEntry {
  final String userId;
  final String displayName;
  final String? avatarUrl;
  final int stars;
  final int rank;
  final int booksRead;
  final int quizzesCompleted;

  LeaderboardEntry({
    required this.userId,
    required this.displayName,
    this.avatarUrl,
    required this.stars,
    required this.rank,
    required this.booksRead,
    required this.quizzesCompleted,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      userId: json['user_id'] as String,
      displayName: json['display_name'] as String,
      avatarUrl: json['avatar_url'] as String?,
      stars: json['stars'] as int,
      rank: json['rank'] as int,
      booksRead: json['books_read'] as int? ?? 0,
      quizzesCompleted: json['quizzes_completed'] as int? ?? 0,
    );
  }
}
