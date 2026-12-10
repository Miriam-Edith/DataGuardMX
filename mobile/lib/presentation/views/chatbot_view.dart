import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_theme.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../viewmodels/chatbot_viewmodel.dart';

class ChatbotView extends StatefulWidget {
  const ChatbotView({super.key});

  @override
  State<ChatbotView> createState() => _ChatbotViewState();
}

class _ChatbotViewState extends State<ChatbotView> {
  final _ctrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _ctrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    if (text.trim().isEmpty) return;
    _ctrl.clear();
    final auth = context.read<AuthViewModel>();
    final vm = context.read<ChatbotViewModel>();

    await vm.sendMessage(
      text: text,
      userId: auth.user?.id,
      role: auth.user?.role ?? 'ciudadano',
    );
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ChatbotViewModel>();

    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          leading: CircleAvatar(
            backgroundColor: AppTheme.primary.withValues(alpha: 0.12),
            child: const Icon(Icons.shield_outlined, color: AppTheme.primary),
          ),
          title: const Text('Asistente de privacidad'),
          subtitle: const Text('Riesgos, incidentes y derechos ARCO'),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.builder(
            controller: _scrollCtrl,
            padding: const EdgeInsets.all(16),
            itemCount: vm.messages.length,
            itemBuilder: (_, i) {
              final m = vm.messages[i];
              return Align(
                alignment: m.isUser
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: m.isUser
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: [
                    Container(
                      constraints: BoxConstraints(
                        maxWidth: (MediaQuery.sizeOf(context).width * 0.78)
                            .clamp(1.0, 600.0)
                            .toDouble(),
                      ),
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: m.isUser ? AppTheme.primary : AppTheme.darkCard,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(18),
                          topRight: const Radius.circular(18),
                          bottomLeft: Radius.circular(m.isUser ? 18 : 5),
                          bottomRight: Radius.circular(m.isUser ? 5 : 18),
                        ),
                      ),
                      child: Text(
                        m.text,
                        style: TextStyle(
                          color: m.isUser ? AppTheme.darkBg : Colors.white,
                        ),
                      ),
                    ),
                    if (!m.isUser && m.quickReplies.isNotEmpty)
                      Wrap(
                        spacing: 6,
                        children: m.quickReplies
                            .map(
                              (q) => ActionChip(
                                label: Text(
                                  q['text'] ?? '',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                onPressed: () => _send(q['text'] ?? ''),
                              ),
                            )
                            .toList(),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        if (vm.isSending) const LinearProgressIndicator(minHeight: 2),
        const Divider(height: 1),
        ColoredBox(
          color: AppTheme.darkSurface,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      onSubmitted: _send,
                      decoration: const InputDecoration(
                        hintText: 'Pregúntale a Guardia...',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: vm.isSending ? null : () => _send(_ctrl.text),
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
