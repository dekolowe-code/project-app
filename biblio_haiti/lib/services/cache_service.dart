import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/book_model.dart';

class CacheService {
  SharedPreferences? _prefs;

  Future<SharedPreferences> get prefs async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  Future<void> setBooks(String key, List<Book> books) async {
    final p = await prefs;
    final jsonList = books.map((b) => b.toJson()).toList();
    await p.setString(key, jsonEncode(jsonList));
    await p.setInt('${key}_ts', DateTime.now().millisecondsSinceEpoch);
  }

  Future<List<Book>?> getBooks(String key) async {
    final p = await prefs;
    final jsonStr = p.getString(key);
    if (jsonStr == null) return null;
    try {
      final jsonList = jsonDecode(jsonStr) as List<dynamic>;
      return jsonList.map((j) => Book.fromJson(j as Map<String, dynamic>)).toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> setString(String key, String value) async {
    final p = await prefs;
    await p.setString(key, value);
    await p.setInt('${key}_ts', DateTime.now().millisecondsSinceEpoch);
  }

  Future<String?> getString(String key) async {
    final p = await prefs;
    return p.getString(key);
  }

  Future<bool> isStale(String key, {Duration maxAge = const Duration(hours: 1)}) async {
    final p = await prefs;
    final ts = p.getInt('${key}_ts');
    if (ts == null) return true;
    final cachedAt = DateTime.fromMillisecondsSinceEpoch(ts);
    return DateTime.now().difference(cachedAt) > maxAge;
  }

  Future<void> clear(String key) async {
    final p = await prefs;
    await p.remove(key);
    await p.remove('${key}_ts');
  }
}

const String kCacheBooksAll = 'cached_books_all';
const String kCacheBooksRecommended = 'cached_books_recommended';
const String kCacheUserLibrary = 'cached_user_library';
const String kCacheUserProfile = 'cached_user_profile';
