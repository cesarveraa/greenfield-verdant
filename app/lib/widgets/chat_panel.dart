import 'package:material_ui/material_ui.dart';

import '../services/assistant.dart';

/// Conversación con el asistente sobre un tema concreto.
class ChatPanel extends StatefulWidget {
  const ChatPanel({super.key, required this.topic});

  /// Datos del área o de la planta, en texto.
  final String topic;

  @override
  State<ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends State<ChatPanel> {
  final _input = TextEditingController();
  final _messages = <ChatMessage>[];
  bool _waiting = false;
  String? _error;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _waiting) return;
    _input.clear();
    setState(() {
      _messages.add((fromUser: true, text: text));
      _waiting = true;
      _error = null;
    });
    try {
      final answer = await askAssistant(widget.topic, _messages);
      if (!mounted) return;
      setState(() => _messages.add((fromUser: false, text: answer)));
    } catch (e) {
      if (!mounted) return;
      // Se quita la pregunta sin respuesta y se devuelve al campo de texto.
      setState(() {
        _messages.removeLast();
        _input.text = text;
        _error = 'No se pudo consultar al asistente: $e';
      });
    } finally {
      if (mounted) setState(() => _waiting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(8),
              children: [
                for (final m in _messages)
                  Align(
                    alignment: m.fromUser
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Card(
                      color: m.fromUser
                          ? colors.primaryContainer
                          : colors.surfaceContainerHighest,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: SelectableText(m.text),
                      ),
                    ),
                  ),
                if (_waiting)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: LinearProgressIndicator(),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(_error!, style: TextStyle(color: colors.error)),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    onSubmitted: (_) => _send(),
                    decoration: const InputDecoration(
                      hintText: 'Escribe un mensaje…',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _waiting ? null : _send,
                  tooltip: 'Enviar',
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
