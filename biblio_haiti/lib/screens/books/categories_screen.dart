import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../providers/auth_provider.dart';

final categoryBookCountProvider = FutureProvider<Map<String, int>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  try {
    final response = await client.from('books').select('category_id');
    final counts = <String, int>{};
    for (final row in response as List<dynamic>) {
      final catId = row['category_id'] as String;
      counts[catId] = (counts[catId] ?? 0) + 1;
    }
    return counts;
  } catch (_) {
    return {};
  }
});

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final countsAsync = ref.watch(categoryBookCountProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
        title: const Text('Catégories'),
        centerTitle: true,
      ),
      body: countsAsync.when(
        data: (counts) => ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: AppConstants.categories.length,
          itemBuilder: (context, index) {
            final category = AppConstants.categories[index];
            final catId = category['id'] as String;
            final bookCount = counts[catId] ?? 0;
            return _buildCategoryCard(context, category, bookCount);
          },
        ),
        loading: () => ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: AppConstants.categories.length,
          itemBuilder: (context, index) {
            final category = AppConstants.categories[index];
            return _buildCategoryCard(context, category, 0);
          },
        ),
        error: (_, __) => ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: AppConstants.categories.length,
          itemBuilder: (context, index) {
            final category = AppConstants.categories[index];
            return _buildCategoryCard(context, category, 0);
          },
        ),
      ),
    );
  }

  Widget _buildCategoryCard(BuildContext context, Map<String, dynamic> category, int bookCount) {
    return GestureDetector(
      onTap: () => context.push('/category/${category['id']}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Color(category['color'] as int).withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Color(category['color'] as int).withOpacity(0.2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                _getIcon(category['icon'] as String),
                color: Color(category['color'] as int),
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category['name'] as String,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$bookCount livre${bookCount > 1 ? 's' : ''}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: AppColors.textSecondary.withOpacity(0.5),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getIcon(String icon) {
    switch (icon) {
      case 'school': return Icons.school_outlined;
      case 'menu_book': return Icons.menu_book_outlined;
      case 'trending_up': return Icons.trending_up_outlined;
      case 'church': return Icons.church_outlined;
      case 'history_edu': return Icons.history_edu_outlined;
      case 'child_care': return Icons.child_care_outlined;
      default: return Icons.category_outlined;
    }
  }
}
