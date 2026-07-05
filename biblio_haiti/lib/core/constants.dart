class AppConstants {
  AppConstants._();

  static const String appName = 'BIBLIO-HAÏTI';
  static const String tagline = 'Lire \u2022 Apprendre \u2022 Gagner \u2022 Partager';

  static const String onboardingTitle1 = 'Bienvenue sur Biblio-Haïti !';
  static const String onboardingDesc1 = 'Votre bibliothèque numérique haïtienne. Lisez, apprenez et gagnez des récompenses.';

  static const String onboardingTitle2 = 'Lisez sans limites';
  static const String onboardingDesc2 = 'Accédez à des centaines de livres sur l\'histoire, la culture et le développement personnel.';

  static const String onboardingTitle3 = 'Gagnez des Stars';
  static const String onboardingDesc3 = 'Complétez des défis, répondez aux quiz et gagnez des étoiles pour débloquer du contenu premium.';

  static const String onboardingTitle4 = 'Apprenez en vous amusant';
  static const String onboardingDesc4 = 'Testez vos connaissances avec nos quiz sur l\'histoire haïtienne et la culture générale.';

  static const List<Map<String, dynamic>> categories = [
    {'id': 'education', 'name': 'Éducation', 'icon': 'school', 'color': 0xFF10B981, 'bookCount': 125},
    {'id': 'romans', 'name': 'Romans', 'icon': 'menu_book', 'color': 0xFF8B5CF6, 'bookCount': 210},
    {'id': 'dev-perso', 'name': 'Développement personnel', 'icon': 'trending_up', 'color': 0xFFF59E0B, 'bookCount': 98},
    {'id': 'religion', 'name': 'Religion', 'icon': 'church', 'color': 0xFF3B82F6, 'bookCount': 140},
    {'id': 'histoire', 'name': 'Histoire', 'icon': 'history_edu', 'color': 0xFFDC2626, 'bookCount': 75},
    {'id': 'enfants', 'name': 'Enfants', 'icon': 'child_care', 'color': 0xFF06B6D4, 'bookCount': 60},
  ];

  static const List<Map<String, dynamic>> quizDifficulties = [
    {'id': 'facile', 'name': 'Facile', 'reward': 25, 'color': 0xFF10B981, 'icon': 'sentiment_satisfied'},
    {'id': 'moyen', 'name': 'Moyen', 'reward': 50, 'color': 0xFFF59E0B, 'icon': 'sentiment_neutral'},
    {'id': 'difficile', 'name': 'Difficile', 'reward': 75, 'color': 0xFFEF4444, 'icon': 'sentiment_dissatisfied'},
    {'id': 'special', 'name': 'Spécial', 'reward': 100, 'color': 0xFF8B5CF6, 'icon': 'military_tech'},
  ];

  static const List<Map<String, dynamic>> starPacks = [
    {'stars': 100, 'price': 0.99, 'popular': false},
    {'stars': 250, 'price': 1.99, 'popular': true},
    {'stars': 500, 'price': 3.99, 'popular': false},
    {'stars': 1200, 'price': 7.99, 'popular': false},
    {'stars': 2500, 'price': 14.99, 'popular': false},
  ];

  static const List<Map<String, dynamic>> dailyTasks = [
    {'id': 'daily_quiz', 'title': 'Quiz du jour', 'stars': 50, 'action': 'Jouer', 'completed': false},
    {'id': 'read_pages', 'title': 'Lire 20 pages', 'stars': 20, 'action': null, 'completed': false, 'progress': 0, 'target': 20},
    {'id': 'daily_login', 'title': 'Connexion quotidienne', 'stars': 10, 'action': 'Récupérer', 'completed': false},
    {'id': 'watch_ad', 'title': 'Regarder une pub', 'stars': 15, 'action': 'Regarder', 'completed': false},
    {'id': 'invite_friend', 'title': 'Inviter un ami', 'stars': 50, 'action': 'Inviter', 'completed': false},
  ];

  static const List<Map<String, dynamic>> badges = [
    {'id': 'first_read', 'name': 'Première lecture', 'icon': 'menu_book', 'color': 0xFF10B981, 'unlocked': true},
    {'id': 'quiz_master', 'name': 'Quiz Master', 'icon': 'emoji_events', 'color': 0xFFF59E0B, 'unlocked': true},
    {'id': 'avid_reader', 'name': 'Lecteur assidu', 'icon': 'local_library', 'color': 0xFF8B5CF6, 'unlocked': true},
    {'id': 'streak_7', 'name': '7 jours consécutifs', 'icon': 'local_fire_department', 'color': 0xFFEF4444, 'unlocked': true},
    {'id': 'top_10', 'name': 'Top 10 Quiz', 'icon': 'military_tech', 'color': 0xFFDC2626, 'unlocked': true},
    {'id': 'invite_5', 'name': 'Invité 5 amis', 'icon': 'group_add', 'color': 0xFF06B6D4, 'unlocked': false},
  ];
}

class RoutePaths {
  RoutePaths._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String welcomeBack = '/welcome-back';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String categories = '/categories';
  static const String categoryBooks = '/category/:id';
  static const String bookDetail = '/book/:id';
  static const String reader = '/reader/:id';
  static const String library = '/library';
  static const String quizCategories = '/quiz';
  static const String quizQuestions = '/quiz/:id';
  static const String quizResult = '/quiz/result';
  static const String earnStars = '/earn-stars';
  static const String shop = '/shop';
  static const String watchAd = '/watch-ad';
  static const String leaderboard = '/leaderboard';
  static const String profile = '/profile';
  static const String badges = '/badges';
  static const String statistics = '/statistics';
  static const String search = '/search';
  static const String filters = '/filters';
  static const String settings = '/settings';
  static const String admin = '/admin';
  static const String activity = '/activity';
  static const String aiChat = '/ai-chat';
  static const String forgotPassword = '/forgot-password';
  static const String resetPassword = '/reset-password';
}
