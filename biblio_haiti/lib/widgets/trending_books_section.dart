import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../models/book_model.dart';

class TrendingBooksSection extends StatelessWidget {
  final AsyncValue<List<Book>> booksAsync;

  const TrendingBooksSection({
    super.key,
    required this.booksAsync,
  });

  @override
  Widget build(BuildContext context) {
    return booksAsync.when(
      data: (books) {
        if (books.isEmpty) return const SizedBox.shrink();

        final trendingBooks = books.take(10).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Top 10 de la Semaine',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              TextButton(
                onPressed: () => context.push('/categories'),
                child: const Text('Voir tout', style: TextStyle(color: AppColors.gold)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 180,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10), // Reduced left padding to account for the number overflow
            itemCount: trendingBooks.length,
            itemBuilder: (context, index) {
              final book = trendingBooks[index];
              return _buildTrendingCard(context, book, index + 1);
            },
          ),
        ),
      ],
    );
      },
      loading: () => const SizedBox(
        height: 180,
        child: Center(child: CircularProgressIndicator(color: AppColors.gold)),
      ),
      error: (e, _) => const SizedBox.shrink(),
    );
  }

  Widget _buildTrendingCard(BuildContext context, Book book, int rank) {
    return GestureDetector(
      onTap: () => context.push('/book/${book.id}'),
      child: Container(
        width: 150,
        margin: const EdgeInsets.only(right: 12),
        child: Stack(
          children: [
            // Book Cover
            Positioned(
              left: 30, // Shift right to leave space for the giant number
              right: 0,
              top: 0,
              bottom: 20, // Leave space for title/author
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: book.coverUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: book.coverUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            color: AppColors.bgSurface,
                            child: const Center(
                              child: CircularProgressIndicator(color: AppColors.gold),
                            ),
                          ),
                          errorWidget: (_, __, ___) => _buildBookPlaceholder(),
                        )
                      : _buildBookPlaceholder(),
                ),
              ),
            ),
            // Giant Rank Number
            Positioned(
              left: 0,
              bottom: 10,
              child: Text(
                '$rank',
                style: TextStyle(
                  fontSize: 100,
                  fontWeight: FontWeight.w900,
                  color: AppColors.bgBase,
                  height: 1, // Minimize line height so it positions well
                  shadows: [
                    Shadow(
                      color: AppColors.gold.withOpacity(0.8),
                      blurRadius: 2,
                      offset: const Offset(2, 0),
                    ),
                    Shadow(
                      color: AppColors.gold.withOpacity(0.8),
                      blurRadius: 2,
                      offset: const Offset(-2, 0),
                    ),
                    Shadow(
                      color: AppColors.gold.withOpacity(0.8),
                      blurRadius: 2,
                      offset: const Offset(0, 2),
                    ),
                    Shadow(
                      color: AppColors.gold.withOpacity(0.8),
                      blurRadius: 2,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
              ),
            ),
            // Title and Author
            Positioned(
              left: 30,
              right: 0,
              bottom: 0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book.title,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    book.author,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookPlaceholder() {
    return Container(
      color: AppColors.bgSurface,
      child: const Center(
        child: Icon(Icons.menu_book, size: 30, color: AppColors.textSecondary),
      ),
    );
  }
}
