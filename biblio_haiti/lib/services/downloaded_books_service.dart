import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import '../models/book_model.dart';
import 'cache_service.dart';
import 'file_service.dart';

class DownloadedBooksService {
  final FileService _fileService;
  final CacheService _cache;

  DownloadedBooksService(this._fileService, this._cache);

  Future<List<Book>> getDownloadedBooks() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final files = dir.listSync().whereType<File>();

      final bookIds = <String>{};
      for (final file in files) {
        final name = file.path.split('/').last;
        if (name.endsWith('.pdf') || name.endsWith('.epub') || name.endsWith('.txt')) {
          final bookId = name.split('.').first;
          bookIds.add(bookId);
        }
      }

      if (bookIds.isEmpty) return [];

      final cachedBooks = await _cache.getBooks(kCacheBooksAll);
      if (cachedBooks != null) {
        return cachedBooks.where((b) => bookIds.contains(b.id)).toList();
      }

      return [];
    } catch (_) {
      return [];
    }
  }
}

final downloadedBooksServiceProvider = Provider<DownloadedBooksService>((ref) {
  final fileService = ref.watch(fileServiceProvider);
  final cache = CacheService();
  return DownloadedBooksService(fileService, cache);
});

final downloadedBooksProvider = FutureProvider<List<Book>>((ref) async {
  final service = ref.watch(downloadedBooksServiceProvider);
  return service.getDownloadedBooks();
});
