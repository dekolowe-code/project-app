import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/book_provider.dart';
import '../../models/book_model.dart';
import '../reader/book_reader_screen.dart';

class BookDetailScreen extends ConsumerWidget {
  final String bookId;

  const BookDetailScreen({super.key, required this.bookId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookAsync = ref.watch(bookDetailProvider(bookId));

    return bookAsync.when(
      data: (book) => Scaffold(
        backgroundColor: AppColors.bgBase,
        body: _buildContent(context, ref, book),
        bottomNavigationBar: _buildBottomBar(context, ref, book),
      ),
      loading: () => const Scaffold(
        backgroundColor: AppColors.bgBase,
        body: Center(child: CircularProgressIndicator(color: AppColors.gold)),
      ),
      error: (_, __) => Scaffold(
        backgroundColor: AppColors.bgBase,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: AppColors.error),
              const SizedBox(height: 16),
              Text('Livre introuvable', style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => context.go('/home'),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold),
                child: const Text('Retour', style: TextStyle(color: AppColors.bgBase)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref, Book book) {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 320,
          pinned: true,
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.crimson.withOpacity(0.4),
                    AppColors.bgBase,
                  ],
                ),
              ),
              child: Center(
                child: Hero(
                  tag: 'book-${book.id}',
                  child: Container(
                    width: 160,
                    height: 220,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.5),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: book.coverUrl.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: book.coverUrl,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [AppColors.crimson.withOpacity(0.8), AppColors.bgSurface],
                                  ),
                                ),
                                child: const Center(child: CircularProgressIndicator(color: AppColors.gold)),
                              ),
                              errorWidget: (_, __, ___) => _buildPlaceholder(book.title),
                            )
                          : _buildPlaceholder(book.title),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.title,
                  style: Theme.of(context).textTheme.displayMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  book.author,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppColors.gold,
                      ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildInfoChip(context, '${book.rating}', Icons.star, AppColors.gold),
                    const SizedBox(width: 12),
                    _buildInfoChip(context, '${book.totalPages} pages', Icons.menu_book, AppColors.info),
                    const SizedBox(width: 12),
                    _buildInfoChip(context, book.categoryName, Icons.category, AppColors.success),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Synopsis',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  book.description,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    if (!book.isFree && book.starCost != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.bgSurface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.star, color: AppColors.gold, size: 18),
                            const SizedBox(width: 6),
                            Text(
                              '${book.starCost}',
                              style: const TextStyle(
                                color: AppColors.gold,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    if (book.isFree)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.success.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.check_circle, color: AppColors.success, size: 16),
                            SizedBox(width: 6),
                            Text(
                              'Gratuit',
                              style: TextStyle(
                                color: AppColors.success,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context, WidgetRef ref, Book book) {
    final user = ref.watch(currentUserProvider).valueOrNull;
    final isFree = book.isFree;
    final starCost = book.starCost ?? 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.bgBase,
        border: const Border(
          top: BorderSide(color: AppColors.divider),
        ),
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              flex: 1,
              child: OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.favorite_border, size: 18),
                label: const Text('Favoris'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: () => _handleReadBook(context, ref, book),
                icon: Icon(
                  (isFree || starCost == 0) ? Icons.play_arrow : Icons.lock_open,
                  size: 18,
                ),
                label: Text(
                  (isFree || starCost == 0)
                      ? 'Lire maintenant'
                      : 'Débloquer ($starCost ★)',
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleReadBook(BuildContext context, WidgetRef ref, Book book) async {
    if ((book.fileUrl == null || book.fileUrl!.isEmpty) && (book.externalUrl == null || book.externalUrl!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aucun fichier disponible pour ce livre'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final isFree = book.isFree;
    final starCost = book.starCost ?? 0;

    if (isFree || starCost == 0) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => BookReaderScreen(book: book)),
      );
      return;
    }

    final user = ref.read(currentUserProvider).valueOrNull;
    if (user == null) return;

    final isPurchased = await ref.read(currentUserProvider.notifier).isBookPurchased(book.id);
    if (isPurchased) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => BookReaderScreen(book: book)),
      );
      return;
    }

    if (user.stars < starCost) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pas assez d\'étoiles (${user.stars}/${starCost})'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgSurface,
        title: const Text('Débloquer ce livre ?'),
        content: Text('Vous allez dépenser $starCost étoiles pour accéder à ce livre.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold),
            child: Text('Débloquer ($starCost ★)', style: const TextStyle(color: AppColors.bgBase)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await ref.read(currentUserProvider.notifier).spendStars(starCost, book.id);
      if (success && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Livre débloqué !'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => BookReaderScreen(book: book)),
        );
      } else if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erreur lors du déblocage'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Widget _buildInfoChip(BuildContext context, String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.textPrimary,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder(String title) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.crimson.withOpacity(0.8), AppColors.bgSurface],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.menu_book, color: Colors.white, size: 48),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
