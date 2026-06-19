import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/theme.dart';
import '../../providers/book_provider.dart';
import '../../providers/quiz_provider.dart';
import '../../services/mistral_ai_service.dart';
import '../../models/book_model.dart';

class AIChatScreen extends ConsumerStatefulWidget {
  const AIChatScreen({super.key});

  @override
  ConsumerState<AIChatScreen> createState() => _AIChatScreenState();
}

class _AIChatScreenState extends ConsumerState<AIChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, String>> _messages = [];
  final List<Map<String, String>> _history = [];
  bool _isLoading = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _messages.add({
      'role': 'ai',
      'content': "Bonjour ! Je suis l'assistant Biblio-Haïti. 📚\n\nJe peux vous aider à :\n• Trouver un livre\n• Parler de la culture haïtienne\n• Préparer les quiz\n\nQue recherchez-vous ?"
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage({String? quickText}) async {
    final text = quickText ?? _controller.text.trim();
    if (text.isEmpty) return;

    HapticFeedback.lightImpact();

    setState(() {
      _messages.add({'role': 'user', 'content': text});
      _controller.clear();
      _isLoading = true;
    });
    _scrollToBottom();

    try {
      final aiService = ref.read(mistralAIProvider);
      final books = ref.read(allBooksProvider).value ?? [];
      final quizzes = ref.read(quizQuestionsProvider('facile')).value ?? [];

      final response = await aiService.getAIResponse(
        userMessage: text,
        availableBooks: books,
        relevantQuizzes: quizzes,
        conversationHistory: _history,
      );

      _history.add({'role': 'user', 'content': text});
      _history.add({'role': 'assistant', 'content': response});

      setState(() {
        _messages.add({'role': 'ai', 'content': response});
        _isLoading = false;
      });
      _scrollToBottom();
    } catch (e) {
      setState(() {
        _messages.add({'role': 'ai', 'content': "Désolé, une erreur s'est produite. Réessayez plus tard."});
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final books = ref.watch(allBooksProvider).valueOrNull ?? [];

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: AppColors.gradientGold,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.auto_awesome, color: AppColors.bgBase, size: 20),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Assistant IA', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                Text('En ligne', style: TextStyle(fontSize: 11, color: AppColors.success)),
              ],
            ),
          ],
        ),
        backgroundColor: AppColors.bgSurface,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 20),
            onPressed: () {
              setState(() {
                _messages.clear();
                _history.clear();
                _messages.add({
                  'role': 'ai',
                  'content': "Conversation réinitialisée. Comment puis-je vous aider ?"
                });
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.length == 1
                ? _buildWelcomeScreen(books)
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: _messages.length + (_isLoading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _messages.length) {
                        return _buildTypingIndicator();
                      }
                      final msg = _messages[index];
                      final isUser = msg['role'] == 'user';
                      return _buildMessage(msg['content']!, isUser);
                    },
                  ),
          ),
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildWelcomeScreen(List<Book> books) {
    final suggestions = [
      {'icon': Icons.auto_awesome, 'text': 'Recommande-moi un livre', 'color': AppColors.gold},
      {'icon': Icons.history_edu, 'text': "Parle-moi d'Haïti", 'color': AppColors.crimson},
      {'icon': Icons.quiz, 'text': 'Aide-moi pour le quiz', 'color': AppColors.info},
      {'icon': Icons.trending_up, 'text': 'Développement personnel', 'color': AppColors.success},
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 32),
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              gradient: AppColors.gradientGold,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [BoxShadow(color: AppColors.gold.withOpacity(0.3), blurRadius: 20, spreadRadius: 5)],
            ),
            child: const Icon(Icons.auto_awesome, color: AppColors.bgBase, size: 40),
          ),
          const SizedBox(height: 20),
          Text('Assistant Biblio-Haïti', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            'Posez-moi une question ou choisissez une suggestion',
            style: TextStyle(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          ...suggestions.map((s) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GestureDetector(
              onTap: () => _sendMessage(quickText: s['text'] as String),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.bgSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: (s['color'] as Color).withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    Icon(s['icon'] as IconData, color: s['color'] as Color, size: 22),
                    const SizedBox(width: 14),
                    Text(s['text'] as String, style: const TextStyle(fontSize: 15, color: AppColors.textPrimary)),
                    const Spacer(),
                    Icon(Icons.arrow_forward_ios, color: AppColors.textSecondary.withOpacity(0.4), size: 14),
                  ],
                ),
              ),
            ),
          )),
          if (books.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text('Livres populaires', style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 12),
            SizedBox(
              height: 120,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: books.take(5).length,
                itemBuilder: (context, index) {
                  final book = books[index];
                  return GestureDetector(
                    onTap: () => _sendMessage(quickText: 'Parle-moi du livre "${book.title}"'),
                    child: Container(
                      width: 90,
                      margin: const EdgeInsets.only(right: 10),
                      child: Column(
                        children: [
                          Container(
                            height: 80,
                            width: 65,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              color: AppColors.bgSurface,
                            ),
                            child: book.coverUrl.isNotEmpty
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: CachedNetworkImage(
                                      imageUrl: book.coverUrl,
                                      fit: BoxFit.cover,
                                      errorWidget: (_, __, ___) => const Icon(Icons.menu_book, color: AppColors.textSecondary, size: 24),
                                    ),
                                  )
                                : const Icon(Icons.menu_book, color: AppColors.textSecondary, size: 24),
                          ),
                          const SizedBox(height: 4),
                          Text(book.title, style: const TextStyle(fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMessage(String text, bool isUser) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        decoration: BoxDecoration(
          color: isUser ? AppColors.gold : AppColors.bgSurface,
          borderRadius: BorderRadius.circular(18).copyWith(
            bottomRight: isUser ? const Radius.circular(4) : const Radius.circular(18),
            bottomLeft: !isUser ? const Radius.circular(4) : const Radius.circular(18),
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isUser ? AppColors.bgBase : AppColors.textPrimary,
            fontSize: 14,
            height: 1.4,
          ),
        ),
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(18).copyWith(bottomLeft: const Radius.circular(4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDot(0),
            const SizedBox(width: 4),
            _buildDot(1),
            const SizedBox(width: 4),
            _buildDot(2),
          ],
        ),
      ),
    );
  }

  Widget _buildDot(int index) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 600 + (index * 200)),
      builder: (_, __, ___) => Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: AppColors.gold.withOpacity(0.5 + (index * 0.15)),
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: const BoxDecoration(
        color: AppColors.bgSurface,
        border: Border(top: BorderSide(color: AppColors.divider, width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
                maxLines: 3,
                minLines: 1,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
                decoration: InputDecoration(
                  hintText: "Écrivez votre message...",
                  hintStyle: TextStyle(color: AppColors.textSecondary.withOpacity(0.6)),
                  filled: true,
                  fillColor: AppColors.bgBase,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _isLoading ? null : _sendMessage,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: _isLoading ? null : AppColors.gradientGold,
                  color: _isLoading ? AppColors.textSecondary.withOpacity(0.3) : null,
                  shape: BoxShape.circle,
                ),
                child: _isLoading
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.gold))
                    : const Icon(Icons.send, color: AppColors.bgBase, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
