import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'constants.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/welcome/welcome_back_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/reset_password_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/books/categories_screen.dart';
import '../screens/books/category_books_screen.dart';
import '../screens/books/book_detail_screen.dart';
import '../screens/reader/reader_screen.dart';
import '../screens/library/library_screen.dart';
import '../screens/quiz/quiz_categories_screen.dart';
import '../screens/quiz/quiz_questions_screen.dart';
import '../screens/quiz/quiz_result_screen.dart';
import '../screens/stars/earn_stars_screen.dart';
import '../screens/stars/shop_screen.dart';
import '../screens/stars/watch_ad_screen.dart';
import '../screens/social/leaderboard_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/badges_screen.dart';
import '../screens/profile/statistics_screen.dart';
import '../screens/search/search_screen.dart';
import '../screens/search/filters_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/admin/admin_screen.dart';
import '../screens/profile/activity_screen.dart';
import '../screens/chat/ai_chat_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: RoutePaths.splash,
  routes: [
    GoRoute(
      path: RoutePaths.splash,
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: RoutePaths.onboarding,
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: RoutePaths.welcomeBack,
      builder: (context, state) => const WelcomeBackScreen(),
    ),
    GoRoute(
      path: RoutePaths.login,
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: RoutePaths.register,
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: RoutePaths.home,
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: RoutePaths.categories,
      builder: (context, state) => const CategoriesScreen(),
    ),
    GoRoute(
      path: RoutePaths.categoryBooks,
      builder: (context, state) {
        final categoryId = state.pathParameters['id']!;
        return CategoryBooksScreen(categoryId: categoryId);
      },
    ),
    GoRoute(
      path: RoutePaths.bookDetail,
      builder: (context, state) {
        final bookId = state.pathParameters['id']!;
        return BookDetailScreen(bookId: bookId);
      },
    ),
    GoRoute(
      path: RoutePaths.reader,
      builder: (context, state) {
        final bookId = state.pathParameters['id']!;
        return ReaderScreen(bookId: bookId);
      },
    ),
    GoRoute(
      path: RoutePaths.library,
      builder: (context, state) => const LibraryScreen(),
    ),
    GoRoute(
      path: RoutePaths.quizCategories,
      builder: (context, state) => const QuizCategoriesScreen(),
    ),
    GoRoute(
      path: RoutePaths.quizResult,
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>?;
        return QuizResultScreen(
          score: extra?['score'] ?? 0,
          totalQuestions: extra?['totalQuestions'] ?? 10,
          correctAnswers: extra?['correctAnswers'] ?? 0,
          starsEarned: extra?['starsEarned'] ?? 0,
        );
      },
    ),
    GoRoute(
      path: RoutePaths.quizQuestions,
      builder: (context, state) {
        final quizId = state.pathParameters['id']!;
        return QuizQuestionsScreen(quizId: quizId);
      },
    ),
    GoRoute(
      path: RoutePaths.earnStars,
      builder: (context, state) => const EarnStarsScreen(),
    ),
    GoRoute(
      path: RoutePaths.shop,
      builder: (context, state) => const ShopScreen(),
    ),
    GoRoute(
      path: RoutePaths.watchAd,
      builder: (context, state) => const WatchAdScreen(),
    ),
    GoRoute(
      path: RoutePaths.leaderboard,
      builder: (context, state) => const LeaderboardScreen(),
    ),
    GoRoute(
      path: RoutePaths.profile,
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: RoutePaths.badges,
      builder: (context, state) => const BadgesScreen(),
    ),
    GoRoute(
      path: RoutePaths.statistics,
      builder: (context, state) => const StatisticsScreen(),
    ),
    GoRoute(
      path: RoutePaths.search,
      builder: (context, state) => const SearchScreen(),
    ),
    GoRoute(
      path: RoutePaths.filters,
      builder: (context, state) => const FiltersScreen(),
    ),
    GoRoute(
      path: RoutePaths.settings,
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: RoutePaths.forgotPassword,
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    GoRoute(
      path: RoutePaths.resetPassword,
      builder: (context, state) => const ResetPasswordScreen(),
    ),
    GoRoute(
      path: RoutePaths.admin,
      builder: (context, state) => const AdminScreen(),
    ),
    GoRoute(
      path: RoutePaths.activity,
      builder: (context, state) => const ActivityScreen(),
    ),
    GoRoute(
      path: RoutePaths.aiChat,
      builder: (context, state) => const AIChatScreen(),
    ),
  ],
);
