import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/book_model.dart';
import '../models/quiz_model.dart';

class MistralAIService {
  final Dio _dio = Dio();
  final String _baseUrl = 'https://api.mistral.ai/v1/chat/completions';

  String get _apiKey => dotenv.get('MISTRAL_API_KEY', fallback: '');

  Future<String> getAIResponse({
    required String userMessage,
    required List<Book> availableBooks,
    List<QuizQuestion>? relevantQuizzes,
    List<Map<String, String>>? conversationHistory,
  }) async {
    if (_apiKey.isEmpty || _apiKey == 'VOTRE_CLE_API_MISTRAL') {
      return _fallbackResponse(userMessage, availableBooks);
    }

    try {
      String systemPrompt = """Tu es l'assistant intelligent de BIBLIO-HAÏTI, une application de bibliothèque numérique haïtienne.
Tu es amical, passionné par la culture haïtienne et la lecture.
Tu parles en français. Réponds de manière concise et utile.
Tu peux recommander des livres, parler d'histoire haïtienne, et aider avec les quiz.

Livres disponibles dans la bibliothèque :
${availableBooks.map((b) => '- "${b.title}" par ${b.author} (${b.categoryName}, ${b.totalPages} pages)').join('\n')}
${relevantQuizzes != null && relevantQuizzes.isNotEmpty ? '\nQuiz disponibles sur: ${relevantQuizzes.map((q) => q.category).toSet().join(', ')}' : ''}""";

      final messages = <Map<String, String>>[
        {'role': 'system', 'content': systemPrompt},
      ];

      if (conversationHistory != null) {
        messages.addAll(conversationHistory.take(10));
      }

      messages.add({'role': 'user', 'content': userMessage});

      final response = await _dio.post(
        _baseUrl,
        options: Options(
          headers: {
            'Authorization': 'Bearer $_apiKey',
            'Content-Type': 'application/json',
          },
          receiveTimeout: const Duration(seconds: 15),
          sendTimeout: const Duration(seconds: 15),
        ),
        data: {
          'model': 'mistral-small-latest',
          'messages': messages,
          'max_tokens': 800,
          'temperature': 0.7,
        },
      );

      if (response.statusCode == 200) {
        return response.data['choices'][0]['message']['content'];
      } else {
        return _fallbackResponse(userMessage, availableBooks);
      }
    } catch (e) {
      return _fallbackResponse(userMessage, availableBooks);
    }
  }

  String _fallbackResponse(String message, List<Book> books) {
    final lowerMsg = message.toLowerCase();

    if (lowerMsg.contains('bonjour') || lowerMsg.contains('salut') || lowerMsg.contains('hello')) {
      return "Bonjour ! Comment puis-je vous aider aujourd'hui ? Je peux vous recommander un livre ou parler de la culture haïtienne.";
    }

    if (lowerMsg.contains('livre') || lowerMsg.contains('lire') || lowerMsg.contains('recommande')) {
      if (books.isEmpty) return "Je ne peux pas accéder à la bibliothèque pour le moment, mais revenez bientôt !";
      final recommendations = books.take(3).map((b) => '"${b.title}" de ${b.author}').join(', ');
      return "Je vous recommande : $recommendations. Quel genre de livre vous intéresse ?";
    }

    if (lowerMsg.contains('quiz') || lowerMsg.contains('jeu') || lowerMsg.contains('question')) {
      return "Le quiz est disponible dans l'onglet Défis ! Testez vos connaissances sur l'histoire et la culture haïtienne.";
    }

    if (lowerMsg.contains('haïti') || lowerMsg.contains('haiti') || lowerMsg.contains('histoire')) {
      return "Haïti a une histoire riche ! Le 1er janvier 1804, Haïti est devenue la première république noire indépendante. Voulez-vous en savoir plus ?";
    }

    if (lowerMsg.contains('merci') || lowerMsg.contains('thanks')) {
      return "Avec plaisir ! N'hésitez pas si vous avez d'autres questions. Bonne lecture !";
    }

    return "Je suis l'assistant Biblio-Haïti. Je peux vous aider à trouver un livre, parler de la culture haïtienne, ou répondre à vos questions. Que recherchez-vous ?";
  }
}

final mistralAIProvider = Provider((ref) => MistralAIService());
