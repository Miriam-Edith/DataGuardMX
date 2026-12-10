import 'package:flutter/material.dart';
import '../../core/network/api_service.dart';
import '../../domain/models/models.dart';

class ChatbotViewModel extends ChangeNotifier {
  final ApiService api;

  ChatbotViewModel(this.api);

  bool _isSending = false;
  final List<ChatMessageModel> _messages = [
    ChatMessageModel(
      text:
          '¡Hola! Soy Guardia, tu asistente de privacidad en DataGuardMX. ¿En qué puedo ayudarte hoy?',
      isUser: false,
      quickReplies: const [
        {'text': 'Mi nivel de riesgo', 'action': 'riesgo'},
        {'text': 'Derechos ARCO', 'action': 'derechos arco'},
        {'text': 'Cómo reportar incidente', 'action': 'reportar incidente'},
      ],
    ),
  ];

  bool get isSending => _isSending;
  List<ChatMessageModel> get messages => List.unmodifiable(_messages);

  Future<void> sendMessage({
    required String text,
    required dynamic userId,
    required String role,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _isSending) return;

    _messages.add(ChatMessageModel(text: trimmed, isUser: true));
    _isSending = true;
    notifyListeners();

    try {
      final res = await api.sendChatbotMessage(
        message: trimmed,
        userId: userId,
        context: {'role': role},
        history: _messages
            .take(10)
            .map(
              (m) => {
                'role': m.isUser ? 'user' : 'assistant',
                'content': m.text,
              },
            )
            .toList(),
      );

      final reply = res['reply']?.toString() ?? 'No pude procesar tu mensaje.';
      final rawQuick = res['quickReplies'] as List? ?? [];
      final quick = rawQuick
          .whereType<Map>()
          .map(
            (e) => {
              'text': e['text']?.toString() ?? '',
              'action': e['action']?.toString() ?? e['text']?.toString() ?? '',
            },
          )
          .toList();

      _messages.add(
        ChatMessageModel(text: reply, isUser: false, quickReplies: quick),
      );
    } catch (e) {
      _messages.add(
        ChatMessageModel(
          text: 'Error al conectar con Guardia: $e',
          isUser: false,
        ),
      );
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }
}
