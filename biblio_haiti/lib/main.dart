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

  // Detect if the app was opened by a deep link (e.g. email confirmation).
  // SupabaseAuth already handles the URI internally via uriLinkStream,
  // but the splash screen needs this flag so it can wait for the auth
  // state to settle before navigating.
  try {
    final appLinks = AppLinks();
    final initialUri = await appLinks.getInitialLink();
    isDeepLinkLaunch = initialUri != null;
    if (isDeepLinkLaunch) {
      // Small head-start: give SupabaseAuth a chance to process the URI
      // before the splash screen starts its decision timer.
      await Future.delayed(const Duration(milliseconds: 500));
    }
  } catch (_) {
    isDeepLinkLaunch = false;
  }

  runApp(
    const ProviderScope(
      child: BiblioHaitiApp(),
    ),
  );
}

class BiblioHaitiApp extends ConsumerWidget {
  const BiblioHaitiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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

    return MaterialApp.router(
      title: 'BIBLIO-HAÏTI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      routerConfig: appRouter,
    );
  }
}
