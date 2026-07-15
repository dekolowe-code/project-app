import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'core/router.dart';
import 'core/constants.dart';
import 'core/theme.dart';
import 'providers/auth_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Charger les variables d'environnement
  await dotenv.load(fileName: ".env");

  if (!kIsWeb) {
    
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Color(0xFF0A1628),
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
  }

  try {
    await Supabase.initialize(
      url: dotenv.get('SUPABASE_URL'),
      anonKey: dotenv.get('SUPABASE_ANON_KEY'),
    );
  } catch (_) {
    // Offline — Supabase client still usable for cached data
  }

  // Detect password recovery links to navigate to reset password screen
  // Supabase handles auth automatically, we just need to detect recovery for navigation
  try {
    final appLinks = AppLinks();
    final initialUri = await appLinks.getInitialLink();
    if (initialUri != null) {
      final fragment = initialUri.fragment;
      final query = initialUri.query;
      if (fragment.contains('type=recovery') || query.contains('type=recovery')) {
        // Give Supabase time to process the URI
        await Future.delayed(const Duration(milliseconds: 300));
      }
    }
  } catch (_) {
    // Ignore deep link detection errors
  }

  runApp(
    const ProviderScope(
      child: BiblioHaitiApp(),
    ),
  );
}

class BiblioHaitiApp extends ConsumerStatefulWidget {
  const BiblioHaitiApp({super.key});

  @override
  ConsumerState<BiblioHaitiApp> createState() => _BiblioHaitiAppState();
}

class _BiblioHaitiAppState extends ConsumerState<BiblioHaitiApp> {
  late StreamSubscription<Uri?>? _deepLinkSubscription;

  @override
  void initState() {
    super.initState();
    _setupDeepLinkListener();
  }

  void _setupDeepLinkListener() {
    try {
      final appLinks = AppLinks();
      // Listen for incoming deep links while app is running
      _deepLinkSubscription = appLinks.uriLinkStream.listen((Uri? uri) {
        if (uri != null) {
          final fragment = uri.fragment;
          final query = uri.query;
          if (fragment.contains('type=recovery') || query.contains('type=recovery')) {
            // Trigger password recovery state
            ref.read(passwordRecoveryProvider.notifier).state = true;
          }
        }
      });
    } catch (_) {
      // Ignore deep link listener errors
    }
  }

  @override
  void dispose() {
    _deepLinkSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Navigate when user signs in via deep link (warm-start while on login)
    ref.listen(authStateProvider, (_, next) {
      if (next.valueOrNull?.event == AuthChangeEvent.signedIn) {
        final currentPath = GoRouterState.of(context).matchedLocation;
        final router = GoRouter.of(context);
        if (currentPath == '/login' || currentPath == '/register') {
          router.go(RoutePaths.welcomeBack);
        }
      }
    });

    // Navigate to reset password when PASSWORD_RECOVERY event fires
    ref.listen(passwordRecoveryProvider, (_, recovery) {
      if (recovery) {
        final currentPath = GoRouterState.of(context).matchedLocation;
        if (currentPath != RoutePaths.resetPassword) {
          GoRouter.of(context).go(RoutePaths.resetPassword);
        }
      }
    });

    return MaterialApp.router(
      title: 'BIBLIO-HAÏTI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      routerConfig: appRouter,
    );
  }
}
