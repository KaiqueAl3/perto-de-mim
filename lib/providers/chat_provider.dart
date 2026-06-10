import 'package:flutter/foundation.dart';
import '../models/chat_message.dart';
import '../services/ai_service.dart';

/// Aba Assistente: chat contextual com a IA, mantendo o histórico da conversa.
class ChatProvider extends ChangeNotifier {
  final _ai = AiService();

  final List<ChatMessage> _messages = [
    ChatMessage(
      role: ChatRole.assistant,
      text:
          'Olá! Sou seu assistente do PertoDeMim. 👋\nPosso recomendar lugares, '
          'ajudar com rotas e sugerir o que fazer perto de você. O que procura?',
    ),
  ];
  bool _typing = false;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get typing => _typing;

  Future<void> send(String text, {required String locationContext}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _typing) return;

    _messages.add(ChatMessage(role: ChatRole.user, text: trimmed));
    _typing = true;
    notifyListeners();

    try {
      final reply = await _ai.chat(
        history: _messages,
        locationContext: locationContext,
      );
      _messages.add(ChatMessage(role: ChatRole.assistant, text: reply));
    } catch (e) {
      // FIX: expõe o motivo real da falha (chave inválida, rede, etc.) em vez
      // de uma mensagem genérica — facilita diagnosticar por que "parou".
      final detail = e.toString().replaceFirst('Exception: ', '');
      _messages.add(ChatMessage(
        role: ChatRole.assistant,
        text: 'Não consegui responder agora. ($detail)',
        isError: true,
      ));
    }
    _typing = false;
    notifyListeners();
  }
}
