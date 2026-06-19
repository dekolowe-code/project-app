import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/book_provider.dart';
import '../../models/book_model.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final searchResults = ref.watch(searchBooksProvider(_query));
    final popularBooks = ref.watch(popularBooksProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
        title: TextField(
          controller: _searchController,
          autofocus: true,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: 'Rechercher un livre, auteur...',
            hintStyle: const TextStyle(color: AppColors.textSecondary),
            border: InputBorder.none,
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, color: AppColors.textSecondary),
                    onPressed: () {
                      setState(() {
                        _searchController.clear();
                        _query = '';
                      });
                    },
                  )
                : null,
          ),
          onChanged: (value) {
            setState(() {
              _query = value;
            });
          },
        ),
      ),
      body: _query.isEmpty
          ? _buildPopularSection(context, popularBooks)
          : _buildSearchResults(context, searchResults),
    );
  }

  Widget _buildPopularSection(BuildContext context, AsyncValue<List<Book>> booksAsync) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Populaire', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 16),
        booksAsync.when(
          data: (books) {
            if (books.isEmpty) {
              return const Text('Aucun livre pour le moment', style: TextStyle(color: AppColors.textSecondary));
            }
            return Column(
              children: books.take(5).map((book) => _buildBookTile(context, book)).toList(),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
          error: (_, __) => const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildSearchResults(BuildContext context, AsyncValue<List<Book>> resultsAsync) {
    return resultsAsync.when(
      data: (books) {
        if (books.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.search_off, size: 64, color: AppColors.textSecondary.withOpacity(0.3)),
                const SizedBox(height: 16),
                Text('Aucun résultat pour "$_query"', style: Theme.of(context).textTheme.bodyLarge),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: books.length,
          itemBuilder: (context, index) {
            final book = books[index];
            return _buildBookTile(context, book);
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
      error: (e, _) => Center(child: Text('Erreur: $e')),
    );
  }

  Widget _buildBookTile(BuildContext context, Book book) {
    return GestureDetector(
      onTap: () => context.push('/book/${book.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 64,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: AppColors.bgBase,
              ),
              child: book.coverUrl.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: CachedNetworkImage(
                        imageUrl: book.coverUrl,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => const Icon(Icons.menu_book, color: AppColors.textSecondary, size: 20),
                      ),
                    )
                  : const Icon(Icons.menu_book, color: AppColors.textSecondary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(book.title, style: Theme.of(context).textTheme.labelLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(book.author, style: Theme.of(context).textTheme.bodySmall, maxLines: 1),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (book.rating > 0) ...[
                        const Icon(Icons.star, color: AppColors.gold, size: 12),
                        const SizedBox(width: 2),
                        Text('${book.rating}', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.gold)),
                        const SizedBox(width: 8),
                      ],
                      Text('${book.totalPages} p.', style: Theme.of(context).textTheme.labelSmall),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
