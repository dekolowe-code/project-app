import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/book_model.dart';
import '../models/quiz_model.dart';
import 'auth_provider.dart';

final isAdminProvider = Provider<bool>((ref) {
  final user = ref.watch(currentUserProvider).value;
  if (user == null) return false;
  return true;
});

final adminBooksProvider = FutureProvider<List<Book>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  try {
    final response = await client.from('books').select().order('created_at', ascending: false);
    return (response as List<dynamic>)
        .map((json) => Book.fromJson(json as Map<String, dynamic>))
        .toList();
  } catch (_) {
    return [];
  }
});

final adminQuizProvider = FutureProvider<List<QuizQuestion>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  try {
    final response = await client.from('quiz_questions').select().order('created_at', ascending: false);
    return (response as List<dynamic>)
        .map((json) => QuizQuestion.fromJson(json as Map<String, dynamic>))
        .toList();
  } catch (_) {
    return [];
  }
});

class AdminNotifier {
  final SupabaseClient _client;

  AdminNotifier(this._client);

  Future<String> uploadCoverImage(File imageFile) async {
    final fileName = 'cover_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await _client.storage.from('book-covers').upload(fileName, imageFile);
    final url = _client.storage.from('book-covers').getPublicUrl(fileName);
    return url;
  }

  Future<String> uploadBookFile(File bookFile, String extension) async {
    final fileName = 'book_${DateTime.now().millisecondsSinceEpoch}.$extension';
    await _client.storage.from('book-files').upload(fileName, bookFile);
    final url = _client.storage.from('book-files').getPublicUrl(fileName);
    return url;
  }

  Future<String> getSignedBookUrl(String fileUrl) async {
    try {
      final path = fileUrl.split('/book-files/').last;
      final signedUrl = await _client.storage.from('book-files').createSignedUrl(path, 3600);
      return signedUrl;
    } catch (_) {
      return fileUrl;
    }
  }

  Future<void> addBook({
    required String title,
    required String author,
    required String description,
    required String categoryId,
    required String categoryName,
    required int totalPages,
    File? coverImage,
    File? bookFile,
    String? fileType,
    bool isPremium = false,
    bool isFree = true,
    int? starCost,
    String language = 'fr',
    bool isRecommended = false,
    String? isbn,
    String? publisher,
    String? externalUrl,
  }) async {
    String? coverUrl;
    String? fileUrl;
    int? fileSize;

    if (coverImage != null) {
      coverUrl = await uploadCoverImage(coverImage);
    }

    if (bookFile != null) {
      fileUrl = await uploadBookFile(bookFile, fileType ?? 'pdf');
      fileSize = await bookFile.length();
    }

    final user = _client.auth.currentUser;

    await _client.from('books').insert({
      'title': title,
      'author': author,
      'description': description,
      'cover_url': coverUrl ?? '',
      'category_id': categoryId,
      'category_name': categoryName,
      'total_pages': totalPages,
      'is_premium': isPremium,
      'is_free': isFree,
      'star_cost': starCost,
      'language': language,
      'is_recommended': isRecommended,
      'file_url': fileUrl,
      'file_type': externalUrl != null ? 'url' : fileType,
      'file_size': fileSize,
      'external_url': externalUrl,
      'isbn': isbn,
      'publisher': publisher,
      'added_by': user?.id,
    });
  }

  Future<void> updateBook(String bookId, Map<String, dynamic> updates) async {
    await _client.from('books').update(updates).eq('id', bookId);
  }

  Future<void> deleteBook(String bookId) async {
    final book = await _client.from('books').select('cover_url, file_url').eq('id', bookId).single();

    if (book['cover_url'] != null && book['cover_url'].toString().isNotEmpty) {
      final coverPath = Uri.parse(book['cover_url'] as String).pathSegments.last;
      try {
        await _client.storage.from('book-covers').remove([coverPath]);
      } catch (_) {}
    }

    if (book['file_url'] != null && book['file_url'].toString().isNotEmpty) {
      final filePath = Uri.parse(book['file_url'] as String).pathSegments.last;
      try {
        await _client.storage.from('book-files').remove([filePath]);
      } catch (_) {}
    }

    await _client.from('books').delete().eq('id', bookId);
  }

  Future<void> addQuizQuestion({
    required String question,
    required List<String> options,
    required int correctIndex,
    required String category,
    required String difficulty,
    String? explanation,
    int points = 10,
    String? quizId,
  }) async {
    await _client.from('quiz_questions').insert({
      'question': question,
      'options': options,
      'correct_index': correctIndex,
      'category': category,
      'difficulty': difficulty,
      'explanation': explanation,
      'points': points,
      'quiz_id': quizId,
    });
  }

  Future<String> createQuiz({
    required String title,
    String? description,
    required String difficulty,
    required int starsReward,
  }) async {
    final response = await _client.from('quizzes').insert({
      'title': title,
      'description': description,
      'difficulty': difficulty,
      'stars_reward': starsReward,
      'is_active': true,
    }).select('id').single();
    return response['id'] as String;
  }

  Future<void> deleteQuiz(String quizId) async {
    await _client.from('quizzes').delete().eq('id', quizId);
  }

  Future<void> toggleQuiz(String quizId, bool isActive) async {
    await _client.from('quizzes').update({'is_active': isActive}).eq('id', quizId);
  }

  Future<void> createQuizFromJson(Map<String, dynamic> json) async {
    final quizId = await createQuiz(
      title: json['title'] as String,
      description: json['description'] as String?,
      difficulty: json['difficulty'] as String? ?? 'facile',
      starsReward: json['starsReward'] as int? ?? 25,
    );

    final questions = json['questions'] as List<dynamic>? ?? [];
    for (final q in questions) {
      await addQuizQuestion(
        question: q['question'] as String,
        options: (q['options'] as List<dynamic>).cast<String>(),
        correctIndex: q['correctIndex'] as int,
        category: q['category'] as String? ?? 'Culture',
        difficulty: json['difficulty'] as String? ?? 'facile',
        explanation: q['explanation'] as String?,
        points: q['points'] as int? ?? 10,
        quizId: quizId,
      );
    }
  }

  Future<void> updateQuizQuestion(String questionId, Map<String, dynamic> updates) async {
    await _client.from('quiz_questions').update(updates).eq('id', questionId);
  }

  Future<void> deleteQuizQuestion(String questionId) async {
    await _client.from('quiz_questions').delete().eq('id', questionId);
  }

  Future<void> toggleRecommended(String bookId, bool isRecommended) async {
    await _client.from('books').update({'is_recommended': isRecommended}).eq('id', bookId);
  }

  Future<void> addDailyChallenge({
    required String title,
    required String description,
    required String challengeType,
    required int starsReward,
    int targetValue = 1,
  }) async {
    await _client.from('daily_challenges').insert({
      'title': title,
      'description': description,
      'challenge_type': challengeType,
      'stars_reward': starsReward,
      'target_value': targetValue,
      'is_active': true,
      'start_date': DateTime.now().toIso8601String(),
      'end_date': DateTime.now().add(const Duration(days: 1)).toIso8601String(),
    });
  }

  Future<void> deleteDailyChallenge(String challengeId) async {
    await _client.from('daily_challenges').delete().eq('id', challengeId);
  }

  Future<void> toggleDailyChallenge(String challengeId, bool isActive) async {
    await _client.from('daily_challenges').update({'is_active': isActive}).eq('id', challengeId);
  }
}

final adminProvider = Provider<AdminNotifier>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return AdminNotifier(client);
});

final adminChallengesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  try {
    final response = await client.from('daily_challenges').select().order('created_at', ascending: false);
    return (response as List<dynamic>).cast<Map<String, dynamic>>();
  } catch (_) {
    return [];
  }
});

final adminQuizzesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  try {
    final response = await client.from('quizzes').select().order('created_at', ascending: false);
    return (response as List<dynamic>).cast<Map<String, dynamic>>();
  } catch (_) {
    return [];
  }
});
