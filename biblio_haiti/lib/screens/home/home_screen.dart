import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/book_provider.dart';
import '../../models/book_model.dart';
import '../../models/user_model.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/star_counter.dart';
import '../../widgets/hero_carousel.dart';
import '../../widgets/reading_streak_widget.dart';
import '../../widgets/trending_books_section.dart';

final dailyChallengesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  try {
    final response = await client
        .from('daily_challenges')
        .select()
        .eq('is_active', true)
        .order('created_at', ascending: false);
    return (response as List<dynamic>).cast<Map<String, dynamic>>();
  } catch (_) {
    return [];
  }
});

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late ScrollController _recommendedScrollController;
  late ScrollController _challengeScrollController;
  Timer? _autoScrollTimer;
  Timer? _challengeAutoScrollTimer;
  bool _isAutoScrolling = true;
  bool _isChallengeAutoScrolling = true;
  DateTime _lastBackPress = DateTime.now();

  @override
  void initState() {
    super.initState();
    _recommendedScrollController = ScrollController();
    _challengeScrollController = ScrollController();
    _startAutoScroll();
    _startChallengeAutoScroll();
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _challengeAutoScrollTimer?.cancel();
    _recommendedScrollController.dispose();
    _challengeScrollController.dispose();
    super.dispose();
  }

  void _startAutoScroll() {
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!_isAutoScrolling || !_recommendedScrollController.hasClients) return;
      final maxScroll = _recommendedScrollController.position.maxScrollExtent;
      final nextScroll = _recommendedScrollController.offset + 160;
      if (nextScroll >= maxScroll) {
        _recommendedScrollController.animateTo(0, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
      } else {
        _recommendedScrollController.animateTo(nextScroll, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
      }
    });
  }

  void _startChallengeAutoScroll() {
    _challengeAutoScrollTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!_isChallengeAutoScrolling || !_challengeScrollController.hasClients) return;
      final maxScroll = _challengeScrollController.position.maxScrollExtent;
      final nextScroll = _challengeScrollController.offset + 280;
      if (nextScroll >= maxScroll) {
        _challengeScrollController.animateTo(0, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
      } else {
        _challengeScrollController.animateTo(nextScroll, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final recommendedBooks = ref.watch(recommendedBooksProvider);
    final dailyChallenges = ref.watch(dailyChallengesProvider);
    final allBooks = ref.watch(allBooksProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final now = DateTime.now();
        if (now.difference(_lastBackPress).inSeconds < 2) {
          SystemNavigator.pop();
        } else {
          _lastBackPress = now;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Appuyez à nouveau pour quitter'),
              duration: Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.bgBase,
        body: SafeArea(
        child: NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (notification is ScrollStartNotification) {
              _isAutoScrolling = false;
            } else if (notification is ScrollEndNotification) {
              Future.delayed(const Duration(seconds: 2), () {
                if (mounted) _isAutoScrolling = true;
              });
            }
            return false;
          },
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: _buildHeader(context, ref, user.value),
              ),
              SliverToBoxAdapter(
                child: _buildSearchBar(context),
              ),
              const SliverToBoxAdapter(
                child: SizedBox(height: 24),
              ),
              const SliverToBoxAdapter(
                child: HeroCarousel(),
              ),
              const SliverToBoxAdapter(
                child: SizedBox(height: 24),
              ),
              SliverToBoxAdapter(
                child: ReadingStreakWidget(
                  currentStreak: user.value?.currentStreak ?? 0,
                  pagesReadToday: user.value?.pagesReadToday ?? 0, 
                  dailyGoalPages: 30, // Default goal for now
                ),
              ),
              const SliverToBoxAdapter(
                child: SizedBox(height: 24),
              ),
              SliverToBoxAdapter(
                child: _buildDailyChallenge(context, dailyChallenges),
              ),
              const SliverToBoxAdapter(
                child: SizedBox(height: 24),
              ),
              SliverToBoxAdapter(
                child: TrendingBooksSection(booksAsync: allBooks),
              ),
              const SliverToBoxAdapter(
                child: SizedBox(height: 24),
              ),
              SliverToBoxAdapter(
                child: _buildRecommendedSection(context, recommendedBooks),
              ),
              SliverToBoxAdapter(
                child: _buildCategoriesSection(context),
              ),
              SliverToBoxAdapter(
                child: _buildContinueReading(context, ref),
              ),
              const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
            ],
          ),
        ),
      ),
        bottomNavigationBar: const BottomNavBar(currentIndex: 0),
        floatingActionButton: FloatingActionButton(
          onPressed: () => context.push('/ai-chat'),
          backgroundColor: AppColors.gold,
          child: const Icon(Icons.chat_bubble_outline, color: AppColors.bgBase),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, WidgetRef ref, UserProfile? user) {
    final displayName = user?.displayName ?? 'Alex';
    final initial = displayName.isNotEmpty ? displayName.substring(0, 1).toUpperCase() : 'A';

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => context.push('/profile'),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.gold, AppColors.crimson],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bonjour, $displayName',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: AppColors.textPrimary,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Continuer votre lecture',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          StarCounter(
            stars: user?.stars ?? 0,
            onTap: () => context.push('/earn-stars'),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () {},
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.bgSurface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.notifications_outlined,
                color: AppColors.textSecondary,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GestureDetector(
        onTap: () => context.push('/search'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.bgSurface,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(Icons.search, color: AppColors.textSecondary, size: 20),
              const SizedBox(width: 12),
              Text(
                'Rechercher un livre, auteur...',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDailyChallenge(BuildContext context, AsyncValue<List<Map<String, dynamic>>> challengesAsync) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Défis du jour', style: Theme.of(context).textTheme.headlineSmall),
              TextButton(
                onPressed: () => context.push('/earn-stars'),
                child: const Text('Voir tout'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          challengesAsync.when(
            data: (challenges) {
              if (challenges.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.bgSurface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.gold.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.local_fire_department, color: AppColors.gold.withOpacity(0.4), size: 24),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Aucun défi pour le moment',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                );
              }
              return SizedBox(
                height: 110,
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification is ScrollStartNotification) {
                      _isChallengeAutoScrolling = false;
                    } else if (notification is ScrollEndNotification) {
                      Future.delayed(const Duration(seconds: 2), () {
                        if (mounted) _isChallengeAutoScrolling = true;
                      });
                    }
                    return false;
                  },
                  child: ListView.builder(
                    controller: _challengeScrollController,
                    scrollDirection: Axis.horizontal,
                    itemCount: challenges.length,
                    itemBuilder: (context, index) {
                      final challenge = challenges[index];
                      return _buildChallengeCard(context, challenge);
                    },
                  ),
                ),
              );
            },
            loading: () => const SizedBox(height: 110, child: Center(child: CircularProgressIndicator(color: AppColors.gold))),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildChallengeCard(BuildContext context, Map<String, dynamic> challenge) {
    final challengeType = challenge['challenge_type'] ?? 'quiz';

    VoidCallback onTap;
    IconData icon;
    switch (challengeType) {
      case 'quiz':
        onTap = () => context.push('/quiz');
        icon = Icons.quiz;
        break;
      case 'read_pages':
        onTap = () => context.push('/library');
        icon = Icons.menu_book;
        break;
      case 'login':
        onTap = () => context.push('/profile');
        icon = Icons.login;
        break;
      case 'special':
        onTap = () => context.push('/earn-stars');
        icon = Icons.star;
        break;
      default:
        onTap = () => context.push('/quiz');
        icon = Icons.local_fire_department;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 260,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.gold.withOpacity(0.15),
              AppColors.crimson.withOpacity(0.08),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.gold.withOpacity(0.2), width: 1),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(gradient: AppColors.gradientGold, borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: AppColors.bgBase, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    challenge['title'] ?? 'Défi',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.gold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    challenge['description'] ?? '',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '+${challenge['stars_reward'] ?? 0} ★',
                      style: const TextStyle(color: AppColors.gold, fontSize: 10, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendedSection(BuildContext context, AsyncValue<List<Book>> books) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Recommandés pour vous', style: Theme.of(context).textTheme.headlineSmall),
              TextButton(
                onPressed: () => context.push('/categories'),
                child: const Text('Voir tout'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 220,
          child: books.when(
            data: (bookList) {
              if (bookList.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.menu_book_outlined, size: 48, color: AppColors.textSecondary.withOpacity(0.3)),
                      const SizedBox(height: 8),
                      Text('Aucun livre recommandé', style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                );
              }
              return ListView.builder(
                controller: _recommendedScrollController,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: bookList.length,
                itemBuilder: (context, index) {
                  final book = bookList[index];
                  return _buildBookCard(context, book);
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
            error: (e, _) => const Center(child: Text('Erreur de chargement')),
          ),
        ),
      ],
    );
  }

  Widget _buildBookCard(BuildContext context, Book book) {
    return GestureDetector(
      onTap: () => context.push('/book/${book.id}'),
      child: Container(
        width: 140,
        margin: const EdgeInsets.only(right: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 160,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: book.coverUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: book.coverUrl,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        placeholder: (_, __) => Container(
                          color: AppColors.bgSurface,
                          child: const Center(child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.gold)),
                        ),
                        errorWidget: (_, __, ___) => _buildBookPlaceholder(),
                      )
                    : _buildBookPlaceholder(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              book.title,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 13),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              book.author,
              style: Theme.of(context).textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookPlaceholder() {
    return Container(
      color: AppColors.bgSurface,
      child: Center(
        child: Icon(Icons.menu_book, size: 40, color: AppColors.textSecondary.withOpacity(0.5)),
      ),
    );
  }

  Widget _buildCategoriesSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Catégories', style: Theme.of(context).textTheme.headlineSmall),
              TextButton(
                onPressed: () => context.push('/categories'),
                child: const Text('Voir tout'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: AppConstants.categories.map((cat) {
              return _buildCategoryChip(context, cat);
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryChip(BuildContext context, Map<String, dynamic> category) {
    return GestureDetector(
      onTap: () => context.push('/category/${category['id']}'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Color(category['color'] as int).withOpacity(0.3), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Color(category['color'] as int).withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                _getCategoryIcon(category['icon'] as String),
                color: Color(category['color'] as int),
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Text(category['name'] as String, style: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 13)),
          ],
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String iconName) {
    switch (iconName) {
      case 'school': return Icons.school_outlined;
      case 'menu_book': return Icons.menu_book_outlined;
      case 'trending_up': return Icons.trending_up_outlined;
      case 'church': return Icons.church_outlined;
      case 'history_edu': return Icons.history_edu_outlined;
      case 'child_care': return Icons.child_care_outlined;
      default: return Icons.category_outlined;
    }
  }

  Widget _buildContinueReading(BuildContext context, WidgetRef ref) {
    final userLibrary = ref.watch(userLibraryProvider);
    final allBooks = ref.watch(allBooksProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text('Reprendre la lecture', style: Theme.of(context).textTheme.headlineSmall),
        ),
        const SizedBox(height: 12),
        userLibrary.when(
          data: (books) {
            if (books.isNotEmpty) {
              final book = books.first;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: GestureDetector(
                  onTap: () => context.push('/book/${book.id}'),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: AppColors.bgSurface, borderRadius: BorderRadius.circular(16)),
                    child: Row(
                      children: [
                        Container(
                          width: 60,
                          height: 80,
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), color: AppColors.bgBase),
                          child: book.coverUrl.isNotEmpty
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: CachedNetworkImage(
                                    imageUrl: book.coverUrl,
                                    fit: BoxFit.cover,
                                    errorWidget: (_, __, ___) => const Icon(Icons.menu_book, color: AppColors.textSecondary),
                                  ),
                                )
                              : const Icon(Icons.menu_book, color: AppColors.textSecondary),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(book.title, style: Theme.of(context).textTheme.labelLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 4),
                              Text(book.author, style: Theme.of(context).textTheme.bodySmall),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () => context.push('/reader/${book.id}'),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(gradient: AppColors.gradientGold, borderRadius: BorderRadius.circular(12)),
                            child: const Icon(Icons.play_arrow, color: AppColors.bgBase),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            return _buildSuggestedBooks(context, allBooks);
          },
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Center(child: CircularProgressIndicator(color: AppColors.gold)),
          ),
          error: (_, __) => _buildSuggestedBooks(context, allBooks),
        ),
      ],
    );
  }

  Widget _buildSuggestedBooks(BuildContext context, AsyncValue<List<Book>> booksAsync) {
    return booksAsync.when(
      data: (books) {
        if (books.isEmpty) return const SizedBox.shrink();
        final suggested = books.take(5).toList();
        return SizedBox(
          height: 180,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: suggested.length,
            itemBuilder: (context, index) {
              final book = suggested[index];
              return GestureDetector(
                onTap: () => context.push('/book/${book.id}'),
                child: Container(
                  width: 120,
                  margin: const EdgeInsets.only(right: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 130,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 3))],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: book.coverUrl.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: book.coverUrl,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  errorWidget: (_, __, ___) => Container(color: AppColors.bgSurface, child: const Icon(Icons.menu_book, color: AppColors.textSecondary)),
                                )
                              : Container(color: AppColors.bgSurface, child: const Icon(Icons.menu_book, color: AppColors.textSecondary)),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(book.title, style: Theme.of(context).textTheme.labelSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(book.author, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
      loading: () => const SizedBox(height: 180, child: Center(child: CircularProgressIndicator(color: AppColors.gold))),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}
