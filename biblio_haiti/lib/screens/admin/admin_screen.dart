import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../providers/admin_provider.dart';
import '../../providers/book_provider.dart';
import '../../providers/quiz_provider.dart';
import '../../services/cache_service.dart';
import '../../models/book_model.dart';
import '../../models/quiz_model.dart';

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
        title: const Text('Administration'),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.gold,
          tabs: const [
            Tab(icon: Icon(Icons.menu_book), text: 'Livres'),
            Tab(icon: Icon(Icons.quiz), text: 'Quiz'),
            Tab(icon: Icon(Icons.local_fire_department), text: 'Défis'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _BooksTab(),
          _QuizTab(),
          _ChallengesTab(),
        ],
      ),
    );
  }
}

class _BooksTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final booksAsync = ref.watch(adminBooksProvider);

    return Scaffold(
      body: booksAsync.when(
        data: (books) {
          if (books.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.menu_book_outlined, size: 64, color: AppColors.textSecondary.withOpacity(0.3)),
                  const SizedBox(height: 16),
                  Text('Aucun livre', style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 8),
                  Text('Ajoutez votre premier livre', style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: books.length,
            itemBuilder: (context, index) => _BookCard(book: books[index]),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
        error: (e, _) => Center(child: Text('Erreur: $e')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddBookSheet(context, ref),
        backgroundColor: AppColors.gold,
        child: const Icon(Icons.add, color: AppColors.bgBase),
      ),
    );
  }

  void _showAddBookSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _AddBookSheet(),
    );
  }
}

class _BookCard extends ConsumerWidget {
  final Book book;
  const _BookCard({required this.book});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 70,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: AppColors.bgBase,
            ),
            child: book.coverUrl.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(book.coverUrl, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(Icons.menu_book, color: AppColors.textSecondary)),
                  )
                : const Icon(Icons.menu_book, color: AppColors.textSecondary),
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
                    _tag(book.categoryName, AppColors.gold),
                    const SizedBox(width: 6),
                    _tag('${book.totalPages} p.', AppColors.textSecondary),
                    if (book.fileType != null) ...[
                      const SizedBox(width: 6),
                      _tag(book.fileType!.toUpperCase(), AppColors.crimson),
                    ],
                    if (book.isRecommended) ...[
                      const SizedBox(width: 6),
                      _tag('★ Recommandé', AppColors.gold),
                    ],
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton(
            icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
            color: AppColors.bgSurface,
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'recommended',
                child: Row(
                  children: [
                    Icon(book.isRecommended ? Icons.star : Icons.star_border, color: AppColors.gold, size: 20),
                    const SizedBox(width: 8),
                    Text(book.isRecommended ? 'Retirer recommandation' : 'Recommander'),
                  ],
                ),
              ),
              const PopupMenuItem(value: 'delete', child: Text('Supprimer', style: TextStyle(color: AppColors.error))),
            ],
            onSelected: (value) async {
              if (value == 'recommended') {
                await ref.read(adminProvider).toggleRecommended(book.id, !book.isRecommended);
                ref.invalidate(adminBooksProvider);
              } else if (value == 'delete') {
                _confirmDelete(context, ref, book.id);
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _tag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(text, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref, String bookId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgSurface,
        title: const Text('Supprimer ce livre ?'),
        content: const Text('Cette action est irréversible.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(adminProvider).deleteBook(bookId);
              ref.invalidate(adminBooksProvider);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}

class _AddBookSheet extends ConsumerStatefulWidget {
  const _AddBookSheet();

  @override
  ConsumerState<_AddBookSheet> createState() => _AddBookSheetState();
}

class _AddBookSheetState extends ConsumerState<_AddBookSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _authorCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _pagesCtrl = TextEditingController(text: '0');
  final _isbnCtrl = TextEditingController();
  final _publisherCtrl = TextEditingController();
  final _externalUrlCtrl = TextEditingController();
  final _starCostCtrl = TextEditingController();

  String _categoryId = 'romans';
  String _categoryName = 'Romans';
  String _fileType = 'pdf';
  bool _isPremium = false;
  bool _isFree = true;
  bool _isRecommended = false;
  bool _isLoading = false;
  bool _useUrl = false;

  File? _coverImage;
  File? _bookFile;

  final _picker = ImagePicker();

  @override
  void dispose() {
    _titleCtrl.dispose();
    _authorCtrl.dispose();
    _descCtrl.dispose();
    _pagesCtrl.dispose();
    _isbnCtrl.dispose();
    _publisherCtrl.dispose();
    _externalUrlCtrl.dispose();
    _starCostCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickCover() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked != null) setState(() => _coverImage = File(picked.path));
  }

  Future<void> _pickFile() async {
    final picked = await _picker.pickMedia();
    if (picked != null) {
      final ext = picked.path.split('.').last.toLowerCase();
      setState(() {
        _bookFile = File(picked.path);
        if (['pdf', 'epub', 'txt'].contains(ext)) {
          _fileType = ext;
        }
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_useUrl && _externalUrlCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Entrez une URL pour le livre en ligne'), backgroundColor: AppColors.error),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final starCost = _isPremium ? int.tryParse(_starCostCtrl.text) ?? 10 : null;

      await ref.read(adminProvider).addBook(
        title: _titleCtrl.text.trim(),
        author: _authorCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        categoryId: _categoryId,
        categoryName: _categoryName,
        totalPages: int.tryParse(_pagesCtrl.text) ?? 0,
        coverImage: _coverImage,
        bookFile: _useUrl ? null : _bookFile,
        fileType: _useUrl ? null : (_bookFile != null ? _fileType : null),
        isPremium: _isPremium,
        isFree: _isPremium ? false : _isFree,
        starCost: starCost,
        isRecommended: _isRecommended,
        isbn: _isbnCtrl.text.isNotEmpty ? _isbnCtrl.text.trim() : null,
        publisher: _publisherCtrl.text.isNotEmpty ? _publisherCtrl.text.trim() : null,
        externalUrl: _useUrl ? _externalUrlCtrl.text.trim() : null,
      );

      if (mounted) {
        ref.invalidate(adminBooksProvider);
        ref.invalidate(allBooksProvider);
        ref.invalidate(recommendedBooksProvider);
        final cache = CacheService();
        await cache.clear(kCacheBooksAll);
        await cache.clear(kCacheBooksRecommended);
        if (!mounted) return;
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context);
        messenger.showSnackBar(
          const SnackBar(content: Text('Livre ajouté avec succès !'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: const BoxDecoration(
        color: AppColors.bgBase,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(color: AppColors.textSecondary.withOpacity(0.3), borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text('Ajouter un livre', style: Theme.of(context).textTheme.headlineSmall),
          ),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  _field('Titre', _titleCtrl, required: true),
                  _field('Auteur', _authorCtrl, required: true),
                  _field('Description', _descCtrl, maxLines: 3),
                  _field('Nombre de pages', _pagesCtrl, keyboard: TextInputType.number),
                  _field('ISBN (optionnel)', _isbnCtrl),
                  _field('Éditeur (optionnel)', _publisherCtrl),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _categoryId,
                    dropdownColor: AppColors.bgSurface,
                    decoration: _inputDecoration('Catégorie'),
                    items: AppConstants.categories.map((c) =>
                      DropdownMenuItem(value: c['id'] as String, child: Text(c['name'] as String))
                    ).toList(),
                    onChanged: (v) {
                      if (v != null) {
                        final cat = AppConstants.categories.firstWhere((c) => c['id'] == v);
                        setState(() { _categoryId = v; _categoryName = cat['name'] as String; });
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _fileType,
                    dropdownColor: AppColors.bgSurface,
                    decoration: _inputDecoration('Type de fichier'),
                    items: const [
                      DropdownMenuItem(value: 'pdf', child: Text('PDF')),
                      DropdownMenuItem(value: 'epub', child: Text('EPUB')),
                      DropdownMenuItem(value: 'txt', child: Text('TXT')),
                    ],
                    onChanged: (v) { if (v != null) setState(() => _fileType = v); },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: _radioTile('Fichier', !_useUrl, () => setState(() => _useUrl = false))),
                      const SizedBox(width: 12),
                      Expanded(child: _radioTile('URL', _useUrl, () => setState(() => _useUrl = true))),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_useUrl)
                    _field('URL du livre en ligne', _externalUrlCtrl, keyboard: TextInputType.url)
                  else ...[
                    _filePicker('Fichier livre (PDF/EPUB)', _bookFile?.path ?? 'Aucun fichier sélectionné', _pickFile),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 12),
                  _filePicker('Couverture', _coverImage?.path ?? 'Aucun fichier sélectionné', _pickCover),
                  const SizedBox(height: 20),
                  SwitchListTile(
                    title: const Text('Gratuit'),
                    value: _isFree,
                    activeColor: AppColors.gold,
                    onChanged: (v) => setState(() => _isFree = v),
                  ),
                  SwitchListTile(
                    title: const Text('Premium'),
                    value: _isPremium,
                    activeColor: AppColors.gold,
                    onChanged: (v) => setState(() => _isPremium = v),
                  ),
                  if (_isPremium) ...[
                    const SizedBox(height: 8),
                    _field('Étoiles requises pour débloquer', _starCostCtrl, keyboard: TextInputType.number),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Text('Le livre sera verrouillé. Les utilisateurs devront dépenser des étoiles pour y accéder.',
                        style: TextStyle(color: AppColors.textSecondary.withOpacity(0.7), fontSize: 12),
                      ),
                    ),
                  ],
                  SwitchListTile(
                    title: const Text('Recommandé'),
                    value: _isRecommended,
                    activeColor: AppColors.gold,
                    onChanged: (v) => setState(() => _isRecommended = v),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: AppColors.bgBase,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: _isLoading
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.bgBase))
                          : const Text('Ajouter le livre', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl, {bool required = false, int maxLines = 1, TextInputType? keyboard}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: ctrl,
        maxLines: maxLines,
        keyboardType: keyboard,
        style: const TextStyle(color: AppColors.textPrimary),
        validator: required ? (v) => v == null || v.isEmpty ? 'Requis' : null : null,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: AppColors.textSecondary),
          filled: true,
          fillColor: AppColors.bgSurface,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.gold, width: 1.5)),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: AppColors.textSecondary),
      filled: true,
      fillColor: AppColors.bgSurface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.gold, width: 1.5)),
    );
  }

  Widget _radioTile(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.gold.withOpacity(0.15) : AppColors.bgSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? AppColors.gold : AppColors.textSecondary.withOpacity(0.2), width: selected ? 1.5 : 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: selected ? AppColors.gold : AppColors.textSecondary, size: 18),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(color: selected ? AppColors.gold : AppColors.textSecondary, fontWeight: selected ? FontWeight.w600 : FontWeight.normal)),
          ],
        ),
      ),
    );
  }

  Widget _filePicker(String label, String filename, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.gold.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.attach_file, color: AppColors.gold),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(filename.split('/').last, style: Theme.of(context).textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            const Icon(Icons.upload, color: AppColors.textSecondary, size: 20),
          ],
        ),
      ),
    );
  }
}

class _QuizTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quizzesAsync = ref.watch(adminQuizzesProvider);

    return Scaffold(
      body: quizzesAsync.when(
        data: (quizzes) {
          if (quizzes.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.quiz_outlined, size: 64, color: AppColors.textSecondary.withOpacity(0.3)),
                  const SizedBox(height: 16),
                  Text('Aucun quiz', style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 8),
                  Text('Créez votre premier quiz', style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: quizzes.length,
            itemBuilder: (context, index) => _QuizItemCard(quiz: quizzes[index]),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
        error: (e, _) => Center(child: Text('Erreur: $e')),
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.small(
            heroTag: 'import_json_quiz',
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => const _ImportQuizJsonSheet(),
            ),
            backgroundColor: AppColors.info,
            child: const Icon(Icons.file_upload, color: Colors.white, size: 20),
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'create_quiz',
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => const _CreateQuizSheet(),
            ),
            backgroundColor: AppColors.gold,
            child: const Icon(Icons.add, color: AppColors.bgBase),
          ),
        ],
      ),
    );
  }
}

class _QuizItemCard extends ConsumerWidget {
  final Map<String, dynamic> quiz;
  const _QuizItemCard({required this.quiz});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isActive = quiz['is_active'] as bool? ?? false;
    final color = _getDifficultyColor(quiz['difficulty'] ?? 'facile');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        childrenPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.quiz, color: color, size: 22),
        ),
        title: Text(quiz['title'] ?? '', style: Theme.of(context).textTheme.labelLarge),
        subtitle: Row(
          children: [
            _tag('${quiz['question_count'] ?? 0} questions', AppColors.textSecondary),
            const SizedBox(width: 6),
            _tag('${quiz['stars_reward'] ?? 0} ★', AppColors.gold),
          ],
        ),
        trailing: PopupMenuButton(
          icon: Icon(isActive ? Icons.more_vert : Icons.more_vert, color: AppColors.textSecondary, size: 20),
          color: AppColors.bgSurface,
          itemBuilder: (_) => [
            PopupMenuItem(
              value: 'add_question',
              child: Row(
                children: [
                  Icon(Icons.add, color: AppColors.gold, size: 20),
                  const SizedBox(width: 8),
                  const Text('Ajouter une question'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'toggle',
              child: Row(
                children: [
                  Icon(isActive ? Icons.pause : Icons.play_arrow, color: AppColors.info, size: 20),
                  const SizedBox(width: 8),
                  Text(isActive ? 'Désactiver' : 'Activer'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete, color: AppColors.error, size: 20),
                  SizedBox(width: 8),
                  Text('Supprimer', style: TextStyle(color: AppColors.error)),
                ],
              ),
            ),
          ],
          onSelected: (value) async {
            if (value == 'add_question') {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => _AddQuestionToQuizSheet(quizId: quiz['id'], quizTitle: quiz['title'] ?? ''),
              );
            } else if (value == 'toggle') {
              await ref.read(adminProvider).toggleQuiz(quiz['id'], !isActive);
              ref.invalidate(adminQuizzesProvider);
            } else if (value == 'delete') {
              await ref.read(adminProvider).deleteQuiz(quiz['id']);
              ref.invalidate(adminQuizzesProvider);
            }
          },
        ),
        children: [
          _QuizQuestionsList(quizId: quiz['id']),
        ],
      ),
    );
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty) {
      case 'facile': return const Color(0xFF10B981);
      case 'moyen': return const Color(0xFFF59E0B);
      case 'difficile': return const Color(0xFFEF4444);
      case 'special': return const Color(0xFF8B5CF6);
      default: return AppColors.gold;
    }
  }

  Widget _tag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(text, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }
}

class _QuizQuestionsList extends ConsumerWidget {
  final String quizId;
  const _QuizQuestionsList({required this.quizId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questionsAsync = ref.watch(quizQuestionsProvider(quizId));

    return questionsAsync.when(
      data: (questions) {
        if (questions.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Aucune question dans ce quiz', style: TextStyle(color: AppColors.textSecondary)),
          );
        }
        return Column(
          children: questions.map((q) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.bgBase,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AppColors.success.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(child: Text('${questions.indexOf(q) + 1}', style: const TextStyle(color: AppColors.success, fontSize: 12, fontWeight: FontWeight.bold))),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(q.question, style: const TextStyle(fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          )).toList(),
        );
      },
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.gold)),
      ),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}

class _CreateQuizSheet extends ConsumerStatefulWidget {
  const _CreateQuizSheet();
  @override
  ConsumerState<_CreateQuizSheet> createState() => _CreateQuizSheetState();
}

class _CreateQuizSheetState extends ConsumerState<_CreateQuizSheet> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _difficulty = 'facile';
  final _starsRewardCtrl = TextEditingController(text: '25');
  bool _isLoading = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _starsRewardCtrl.dispose();
    super.dispose();
  }

  int get _defaultReward {
    switch (_difficulty) {
      case 'facile': return 25;
      case 'moyen': return 50;
      case 'difficile': return 75;
      case 'special': return 100;
      default: return 25;
    }
  }

  Future<void> _submit() async {
    if (_titleCtrl.text.isEmpty) return;
    setState(() => _isLoading = true);

    try {
      await ref.read(adminProvider).createQuiz(
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.isNotEmpty ? _descCtrl.text.trim() : null,
        difficulty: _difficulty,
        starsReward: int.tryParse(_starsRewardCtrl.text) ?? _defaultReward,
      );
      if (mounted) {
        ref.invalidate(adminQuizzesProvider);
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context);
        messenger.showSnackBar(
          const SnackBar(content: Text('Quiz créé !'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: AppColors.bgBase,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40, height: 4,
            decoration: BoxDecoration(color: AppColors.textSecondary.withOpacity(0.3), borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text('Créer un quiz', style: Theme.of(context).textTheme.headlineSmall),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _field('Titre du quiz', _titleCtrl),
                const SizedBox(height: 16),
                _field('Description (optionnel)', _descCtrl),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _difficulty,
                  dropdownColor: AppColors.bgSurface,
                  decoration: InputDecoration(
                    labelText: 'Difficulté',
                    labelStyle: const TextStyle(color: AppColors.textSecondary),
                    filled: true,
                    fillColor: AppColors.bgSurface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'facile', child: Text('Facile (25 ★)')),
                    DropdownMenuItem(value: 'moyen', child: Text('Moyen (50 ★)')),
                    DropdownMenuItem(value: 'difficile', child: Text('Difficile (75 ★)')),
                    DropdownMenuItem(value: 'special', child: Text('Spécial (100 ★)')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _difficulty = v;
                        _starsRewardCtrl.text = '$_defaultReward';
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),
                _field('Étoiles à gagner', _starsRewardCtrl, keyboard: TextInputType.number),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.bgSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Après la création, ajoutez des questions depuis le menu de chaque quiz.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.bgBase,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _isLoading
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.bgBase))
                        : const Text('Créer le quiz', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl, {TextInputType? keyboard}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboard,
      style: const TextStyle(color: AppColors.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        filled: true,
        fillColor: AppColors.bgSurface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.gold, width: 1.5)),
      ),
    );
  }
}

class _AddQuestionToQuizSheet extends ConsumerStatefulWidget {
  final String quizId;
  final String quizTitle;
  const _AddQuestionToQuizSheet({required this.quizId, required this.quizTitle});
  @override
  ConsumerState<_AddQuestionToQuizSheet> createState() => _AddQuestionToQuizSheetState();
}

class _AddQuestionToQuizSheetState extends ConsumerState<_AddQuestionToQuizSheet> {
  final _questionCtrl = TextEditingController();
  final _explanationCtrl = TextEditingController();
  final List<TextEditingController> _optionCtrls = [TextEditingController(), TextEditingController(), TextEditingController(), TextEditingController()];
  int _correctIndex = 0;
  String _category = 'Culture';
  bool _isLoading = false;

  @override
  void dispose() {
    _questionCtrl.dispose();
    _explanationCtrl.dispose();
    for (final c in _optionCtrls) { c.dispose(); }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_questionCtrl.text.isEmpty) return;
    final options = _optionCtrls.map((c) => c.text.trim()).toList();
    if (options.any((o) => o.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Remplissez toutes les options'), backgroundColor: AppColors.error),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await ref.read(adminProvider).addQuizQuestion(
        question: _questionCtrl.text.trim(),
        options: options,
        correctIndex: _correctIndex,
        category: _category,
        difficulty: 'facile',
        explanation: _explanationCtrl.text.isNotEmpty ? _explanationCtrl.text.trim() : null,
        quizId: widget.quizId,
      );
      if (mounted) {
        ref.invalidate(quizQuestionsProvider(widget.quizId));
        ref.invalidate(adminQuizzesProvider);
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context);
        messenger.showSnackBar(
          const SnackBar(content: Text('Question ajoutée !'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: AppColors.bgBase,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40, height: 4,
            decoration: BoxDecoration(color: AppColors.textSecondary.withOpacity(0.3), borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text('Ajouter à : ${widget.quizTitle}', style: Theme.of(context).textTheme.headlineSmall),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _field('Question', _questionCtrl),
                const SizedBox(height: 12),
                ...List.generate(4, (i) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TextFormField(
                    controller: _optionCtrls[i],
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      labelText: 'Option ${String.fromCharCode(65 + i)}',
                      labelStyle: const TextStyle(color: AppColors.textSecondary),
                      filled: true,
                      fillColor: AppColors.bgSurface,
                      prefixIcon: Radio<int>(
                        value: i,
                        groupValue: _correctIndex,
                        activeColor: AppColors.gold,
                        onChanged: (v) => setState(() => _correctIndex = v!),
                      ),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                  ),
                )),
                _field('Explication (optionnel)', _explanationCtrl),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _category,
                  dropdownColor: AppColors.bgSurface,
                  decoration: InputDecoration(
                    labelText: 'Catégorie',
                    labelStyle: const TextStyle(color: AppColors.textSecondary),
                    filled: true,
                    fillColor: AppColors.bgSurface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Culture', child: Text('Culture')),
                    DropdownMenuItem(value: 'Histoire', child: Text('Histoire')),
                    DropdownMenuItem(value: 'Géographie', child: Text('Géographie')),
                    DropdownMenuItem(value: 'Science', child: Text('Science')),
                    DropdownMenuItem(value: 'Littérature', child: Text('Littérature')),
                  ],
                  onChanged: (v) { if (v != null) setState(() => _category = v); },
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.bgBase,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _isLoading
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.bgBase))
                        : const Text('Ajouter la question', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl) {
    return TextFormField(
      controller: ctrl,
      style: const TextStyle(color: AppColors.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        filled: true,
        fillColor: AppColors.bgSurface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.gold, width: 1.5)),
      ),
    );
  }
}

class _ImportQuizJsonSheet extends ConsumerStatefulWidget {
  const _ImportQuizJsonSheet();
  @override
  ConsumerState<_ImportQuizJsonSheet> createState() => _ImportQuizJsonSheetState();
}

class _ImportQuizJsonSheetState extends ConsumerState<_ImportQuizJsonSheet> {
  final _jsonCtrl = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _jsonCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final raw = _jsonCtrl.text.trim();
    if (raw.isEmpty) return;

    setState(() => _isLoading = true);

    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;

      if (json['title'] == null || json['questions'] == null) {
        throw FormatException('Le JSON doit contenir "title" et "questions"');
      }

      final questions = json['questions'] as List;
      if (questions.isEmpty) {
        throw FormatException('Au moins une question est requise');
      }

      await ref.read(adminProvider).createQuizFromJson(json);

      if (mounted) {
        ref.invalidate(adminQuizzesProvider);
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context);
        messenger.showSnackBar(
          SnackBar(
            content: Text('Quiz "${json['title']}" créé avec ${questions.length} questions !'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur JSON: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: AppColors.bgBase,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40, height: 4,
            decoration: BoxDecoration(color: AppColors.textSecondary.withOpacity(0.3), borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text('Importer un quiz (JSON)', style: Theme.of(context).textTheme.headlineSmall),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.bgSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Collez le JSON contenant le quiz et ses questions.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.bgSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.gold.withOpacity(0.2)),
                  ),
                  child: const SelectableText(
                    '{\n'
                    '  "title": "Mon quiz",\n'
                    '  "description": "...",\n'
                    '  "difficulty": "facile",\n'
                    '  "starsReward": 25,\n'
                    '  "questions": [\n'
                    '    {\n'
                    '      "question": "Question ?",\n'
                    '      "options": ["A", "B", "C", "D"],\n'
                    '      "correctIndex": 0,\n'
                    '      "category": "Culture",\n'
                    '      "explanation": "..."\n'
                    '    }\n'
                    '  ]\n'
                    '}',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontFamily: 'monospace'),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _jsonCtrl,
                  maxLines: 15,
                  style: const TextStyle(color: AppColors.textPrimary, fontFamily: 'monospace', fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Collez votre JSON ici...',
                    hintStyle: const TextStyle(color: AppColors.textSecondary),
                    filled: true,
                    fillColor: AppColors.bgSurface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.gold, width: 1.5)),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.bgBase,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _isLoading
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.bgBase))
                        : const Text('Importer le quiz', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChallengesTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final challengesAsync = ref.watch(adminChallengesProvider);

    return Scaffold(
      body: challengesAsync.when(
        data: (challenges) {
          if (challenges.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.local_fire_department_outlined, size: 64, color: AppColors.textSecondary.withOpacity(0.3)),
                  const SizedBox(height: 16),
                  Text('Aucun défi', style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 8),
                  Text('Créez votre premier défi quotidien', style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: challenges.length,
            itemBuilder: (context, index) {
              final challenge = challenges[index];
              return _ChallengeCard(challenge: challenge);
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
        error: (e, _) => Center(child: Text('Erreur: $e')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => const _AddChallengeSheet(),
          );
        },
        backgroundColor: AppColors.gold,
        child: const Icon(Icons.add, color: AppColors.bgBase),
      ),
    );
  }
}

class _ChallengeCard extends ConsumerWidget {
  final Map<String, dynamic> challenge;
  const _ChallengeCard({required this.challenge});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isActive = challenge['is_active'] as bool? ?? false;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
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
              color: isActive ? AppColors.gold.withOpacity(0.2) : AppColors.textSecondary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.local_fire_department,
              color: isActive ? AppColors.gold : AppColors.textSecondary,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(challenge['title'] ?? '', style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 2),
                Text(challenge['description'] ?? '', style: Theme.of(context).textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _tag('${challenge['stars_reward'] ?? 0} ★', AppColors.gold),
                    const SizedBox(width: 6),
                    _tag(challenge['challenge_type'] ?? '', AppColors.info),
                  ],
                ),
              ],
            ),
          ),
          Switch(
            value: isActive,
            activeColor: AppColors.gold,
            onChanged: (value) async {
              await ref.read(adminProvider).toggleDailyChallenge(challenge['id'], value);
              ref.invalidate(adminChallengesProvider);
            },
          ),
          PopupMenuButton(
            icon: const Icon(Icons.more_vert, color: AppColors.textSecondary, size: 20),
            color: AppColors.bgSurface,
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'delete', child: Text('Supprimer', style: TextStyle(color: AppColors.error))),
            ],
            onSelected: (value) async {
              if (value == 'delete') {
                await ref.read(adminProvider).deleteDailyChallenge(challenge['id']);
                ref.invalidate(adminChallengesProvider);
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _tag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(text, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }
}

class _AddChallengeSheet extends ConsumerStatefulWidget {
  const _AddChallengeSheet();
  @override
  ConsumerState<_AddChallengeSheet> createState() => _AddChallengeSheetState();
}

class _AddChallengeSheetState extends ConsumerState<_AddChallengeSheet> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _starsCtrl = TextEditingController(text: '50');
  String _challengeType = 'quiz';
  bool _isLoading = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _starsCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_titleCtrl.text.isEmpty || _descCtrl.text.isEmpty) return;
    setState(() => _isLoading = true);

    try {
      await ref.read(adminProvider).addDailyChallenge(
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        challengeType: _challengeType,
        starsReward: int.tryParse(_starsCtrl.text) ?? 50,
      );
      if (mounted) {
        ref.invalidate(adminChallengesProvider);
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context);
        messenger.showSnackBar(
          const SnackBar(content: Text('Défi créé !'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: AppColors.bgBase,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40, height: 4,
            decoration: BoxDecoration(color: AppColors.textSecondary.withOpacity(0.3), borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text('Créer un défi', style: Theme.of(context).textTheme.headlineSmall),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _field('Titre du défi', _titleCtrl),
                const SizedBox(height: 16),
                _field('Description', _descCtrl),
                const SizedBox(height: 16),
                _field('Étoiles récompense', _starsCtrl, keyboard: TextInputType.number),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _challengeType,
                  dropdownColor: AppColors.bgSurface,
                  decoration: InputDecoration(
                    labelText: 'Type de défi',
                    labelStyle: const TextStyle(color: AppColors.textSecondary),
                    filled: true,
                    fillColor: AppColors.bgSurface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'quiz', child: Text('Quiz')),
                    DropdownMenuItem(value: 'read_pages', child: Text('Lire des pages')),
                    DropdownMenuItem(value: 'login', child: Text('Connexion')),
                    DropdownMenuItem(value: 'special', child: Text('Spécial')),
                  ],
                  onChanged: (v) { if (v != null) setState(() => _challengeType = v); },
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.bgBase,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _isLoading
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.bgBase))
                        : const Text('Créer le défi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl, {TextInputType? keyboard}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboard,
      style: const TextStyle(color: AppColors.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        filled: true,
        fillColor: AppColors.bgSurface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.gold, width: 1.5)),
      ),
    );
  }
}
