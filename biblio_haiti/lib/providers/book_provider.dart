import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/book_model.dart';
import 'auth_provider.dart';
import '../services/file_service.dart';
import '../services/cache_service.dart';

final cacheServiceProvider = Provider<CacheService>((ref) => CacheService());

final isDownloadedProvider = FutureProvider.family<bool, Book>((ref, book) async {
  final fileService = ref.watch(fileServiceProvider);
  final extension = book.fileType ?? (book.fileUrl?.split('.').last ?? 'pdf');
  final fileName = '${book.id}.$extension';
  return fileService.isFileDownloaded(fileName);
});

final allBooksProvider = FutureProvider<List<Book>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  final cache = ref.read(cacheServiceProvider);

  final stale = await cache.isStale(kCacheBooksAll);
  final cached = await cache.getBooks(kCacheBooksAll);

  if (cached != null && !stale) return cached;

  try {
    final response = await client
        .from('books')
        .select()
        .order('created_at', ascending: false);
    final books = (response as List<dynamic>)
        .map((json) => Book.fromJson(json as Map<String, dynamic>))
        .toList();
    await cache.setBooks(kCacheBooksAll, books);
    return books;
  } catch (e) {
    if (cached != null) return cached;
    return [];
  }
});

final booksProvider = FutureProvider.family<List<Book>, String?>((ref, categoryId) async {
  final client = ref.watch(supabaseClientProvider);
  final cache = ref.read(cacheServiceProvider);
  final cacheKey = 'cached_books_cat_${categoryId ?? 'all'}';

  try {
    var query = client.from('books').select();
    if (categoryId != null && categoryId != 'all') {
      query = query.eq('category_id', categoryId);
    }
    final response = await query.order('created_at', ascending: false);
    final books = (response as List<dynamic>)
        .map((json) => Book.fromJson(json as Map<String, dynamic>))
        .toList();
    await cache.setBooks(cacheKey, books);
    return books;
  } catch (e) {
    final cached = await cache.getBooks(cacheKey);
    if (cached != null) return cached;
    return [];
  }
});

final bookDetailProvider = FutureProvider.family<Book, String>((ref, bookId) async {
  final client = ref.watch(supabaseClientProvider);

  try {
    final response = await client
        .from('books')
        .select()
        .eq('id', bookId)
        .single();
    return Book.fromJson(response);
  } catch (e) {
    final cachedBooks = ref.read(allBooksProvider).valueOrNull;
    if (cachedBooks != null) {
      final match = cachedBooks.where((b) => b.id == bookId).toList();
      if (match.isNotEmpty) return match.first;
    }
    rethrow;
  }
});

final recommendedBooksProvider = FutureProvider<List<Book>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  final cache = ref.read(cacheServiceProvider);

  final stale = await cache.isStale(kCacheBooksRecommended);
  final cached = await cache.getBooks(kCacheBooksRecommended);

  if (cached != null && !stale) return cached;

  try {
    final response = await client
        .from('books')
        .select()
        .eq('is_recommended', true)
        .limit(10);
    final books = (response as List<dynamic>)
        .map((json) => Book.fromJson(json as Map<String, dynamic>))
        .toList();
    await cache.setBooks(kCacheBooksRecommended, books);
    return books;
  } catch (e) {
    if (cached != null) return cached;
    return [];
  }
});

final popularBooksProvider = FutureProvider<List<Book>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  try {
    final response = await client
        .from('books')
        .select()
        .order('read_count', ascending: false)
        .limit(10);
    return (response as List<dynamic>)
        .map((json) => Book.fromJson(json as Map<String, dynamic>))
        .toList();
  } catch (_) {
    return [];
  }
});

final searchBooksProvider = FutureProvider.family<List<Book>, String>((ref, query) async {
  if (query.isEmpty) return [];
  final client = ref.watch(supabaseClientProvider);
  try {
    final response = await client
        .from('books')
        .select()
        .ilike('title', '%$query%')
        .limit(20);
    return (response as List<dynamic>)
        .map((json) => Book.fromJson(json as Map<String, dynamic>))
        .toList();
  } catch (_) {
    return [];
  }
});

final userLibraryProvider = FutureProvider<List<Book>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  final user = ref.watch(currentUserProvider).value;
  final cache = ref.read(cacheServiceProvider);

  if (user == null) {
    final cached = await cache.getBooks(kCacheUserLibrary);
    return cached ?? [];
  }

  try {
    final response = await client
        .from('user_books')
        .select('*, books(*)')
        .eq('user_id', user.id)
        .order('last_read_at', ascending: false);
    final books = (response as List<dynamic>)
        .map((json) => Book.fromJson(json['books'] as Map<String, dynamic>))
        .toList();
    await cache.setBooks(kCacheUserLibrary, books);
    return books;
  } catch (e) {
    final cached = await cache.getBooks(kCacheUserLibrary);
    if (cached != null) return cached;
    return [];
  }
});

final readingProgressProvider = StateNotifierProvider.family<ReadingProgressNotifier, AsyncValue<Map<String, dynamic>>, String>(
  (ref, bookId) => ReadingProgressNotifier(ref, bookId),
);

class ReadingProgressNotifier extends StateNotifier<AsyncValue<Map<String, dynamic>>> {
  final Ref _ref;
  final String _bookId;

  ReadingProgressNotifier(this._ref, this._bookId) : super(const AsyncValue.loading()) {
    _loadProgress();
  }

  SupabaseClient get _client => _ref.read(supabaseClientProvider);

  Future<void> _loadProgress() async {
    try {
      final user = _ref.read(currentUserProvider).value;
      if (user == null) {
        state = const AsyncValue.data({});
        return;
      }
      final response = await _client
          .from('user_books')
          .select()
          .eq('user_id', user.id)
          .eq('book_id', _bookId)
          .maybeSingle();
      if (response != null) {
        state = AsyncValue.data(response as Map<String, dynamic>);
      } else {
        state = const AsyncValue.data({});
      }
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> updateProgress(int currentPage) async {
    final user = _ref.read(currentUserProvider).value;
    if (user == null) return;
    final currentData = state.value ?? {};
    await _client.from('user_books').upsert({
      'user_id': user.id,
      'book_id': _bookId,
      'current_page': currentPage,
      'last_read_at': DateTime.now().toIso8601String(),
      'is_completed': currentData['is_completed'] ?? false,
    });
    await _loadProgress();
  }
}
