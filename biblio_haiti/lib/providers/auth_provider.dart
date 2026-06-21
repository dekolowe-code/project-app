import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';

const String _kProfileCacheKey = 'cached_user_profile';

/// Set to true in main() when the app was opened by a deep link (email confirmation).
bool isDeepLinkLaunch = false;

final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

final authStateProvider = StreamProvider<AuthState>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client.auth.onAuthStateChange;
});

final currentUserProvider = StateNotifierProvider<AuthNotifier, AsyncValue<UserProfile?>>((ref) {
  return AuthNotifier(ref);
});

class AuthNotifier extends StateNotifier<AsyncValue<UserProfile?>> {
  final Ref _ref;
  StreamSubscription<AuthState>? _authSubscription;

  AuthNotifier(this._ref) : super(const AsyncValue.loading()) {
    _init();
    _authSubscription = _client.auth.onAuthStateChange.listen(_onAuthStateChanged);
  }

  SupabaseClient get _client => _ref.read(supabaseClientProvider);

  void _onAuthStateChanged(AuthState authState) {
    if (authState.event == AuthChangeEvent.signedIn && authState.session != null) {
      _loadUserProfile(authState.session!.user.id);
    } else if (authState.event == AuthChangeEvent.signedOut) {
      _clearUser();
    }
  }

  Future<void> _clearUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kProfileCacheKey);
    state = const AsyncValue.data(null);
  }

  Future<void> _init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedJson = prefs.getString(_kProfileCacheKey);
      if (cachedJson != null) {
        try {
          final profile = UserProfile.fromJson(jsonDecode(cachedJson));
          state = AsyncValue.data(profile);
        } catch (_) {}
      }

      final session = _client.auth.currentSession;
      if (session != null) {
        await _loadUserProfile(session.user.id);
      } else if (cachedJson == null) {
        state = const AsyncValue.data(null);
      }
    } catch (e, stack) {
      if (state.value == null) {
        state = AsyncValue.error(e, stack);
      }
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadUserProfile(String userId) async {
    try {
      var response = await _client
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (response == null) {
        final errorMsg = 'Profil introuvable. Exécutez le script SQL dans Supabase.';
        state = AsyncValue.error(errorMsg, StackTrace.current);
        return;
      }

      state = AsyncValue.data(UserProfile.fromJson(response));

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kProfileCacheKey, jsonEncode(UserProfile.fromJson(response).toJson()));
    } catch (e, stack) {
      if (state.value == null) {
        state = AsyncValue.error(e, stack);
      }
    }
  }

  Future<void> signInWithEmail(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      
      if (response.user != null) {
        await _loadUserProfile(response.user!.id);
      }
    } catch (e) {
      state = const AsyncValue.data(null);
      if (e.toString().contains('429')) {
        throw Exception('Trop de tentatives. Veuillez attendre quelques minutes.');
      }
      rethrow;
    }
  }

  Future<bool> signUpWithEmail(String email, String password, String displayName) async {
    state = const AsyncValue.loading();
    try {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
        emailRedirectTo: 'io.supabase.bibliohaiti://login-callback',
        data: {'display_name': displayName},
      );

      if (response.session != null) {
        await _loadUserProfile(response.user!.id);
        return false;
      } else {
        state = const AsyncValue.data(null);
        return true;
      }
    } catch (e) {
      state = const AsyncValue.data(null);
      if (e.toString().contains('429')) {
        throw Exception('Limite de création de compte atteinte. Réessayez plus tard.');
      }
      rethrow;
    }
  }

  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } finally {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kProfileCacheKey);
      state = const AsyncValue.data(null);
    }
  }

  Future<void> updateProfile(Map<String, dynamic> updates) async {
    final currentUser = state.value;
    if (currentUser == null) return;

    try {
      await _client
          .from('profiles')
          .update(updates)
          .eq('id', currentUser.id);

      await _loadUserProfile(currentUser.id);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> addStars(int amount) async {
    final currentUser = state.value;
    if (currentUser == null || amount <= 0) return;

    try {
      await _client.rpc(
        'increment_stars',
        params: {'user_id': currentUser.id, 'amount': amount},
      );

      state = AsyncValue.data(
        currentUser.copyWith(stars: currentUser.stars + amount),
      );
    } catch (e) {
      final newStars = currentUser.stars + amount;
      await _client
          .from('profiles')
          .update({'stars': newStars})
          .eq('id', currentUser.id);

      state = AsyncValue.data(
        currentUser.copyWith(stars: newStars),
      );
    }
  }

  Future<bool> spendStars(int amount, String bookId) async {
    final currentUser = state.value;
    if (currentUser == null || amount <= 0) return false;

    if (currentUser.stars < amount) return false;

    try {
      final existing = await _client
          .from('purchases')
          .select('id')
          .eq('user_id', currentUser.id)
          .eq('book_id', bookId)
          .maybeSingle();

      if (existing != null) return true;

      await _client.rpc(
        'decrement_stars',
        params: {'user_id': currentUser.id, 'amount': amount},
      );

      await _client.from('purchases').insert({
        'user_id': currentUser.id,
        'book_id': bookId,
        'stars_spent': amount,
      });

      state = AsyncValue.data(
        currentUser.copyWith(stars: currentUser.stars - amount),
      );

      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> isBookPurchased(String bookId) async {
    final currentUser = state.value;
    if (currentUser == null) return false;

    try {
      final existing = await _client
          .from('purchases')
          .select('id')
          .eq('user_id', currentUser.id)
          .eq('book_id', bookId)
          .maybeSingle();
      return existing != null;
    } catch (_) {
      return false;
    }
  }
}
