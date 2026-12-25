import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';

typedef ChatMessage = ({bool fromUser, String text});

/// Pregunta al servidor `asistente/`, que es quien habla con el modelo Llama.
Future<String> askAssistant(
  String context,
  List<ChatMessage> messages, {
  http.Client? client,
}) async {
  if (Config.assistantUrl.isEmpty) {
    throw Exception('falta configurar ASSISTANT_URL');
  }
  final response = await (client?.post ?? http.post)(
    Uri.parse('${Config.assistantUrl}/chat'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      'context': context,
      'messages': [
        for (final m in messages)
          {'role': m.fromUser ? 'user' : 'assistant', 'content': m.text},
      ],
    }),
  ).timeout(const Duration(seconds: 60));
  if (response.statusCode != 200) {
    throw Exception('el asistente respondió ${response.statusCode}');
  }
  return jsonDecode(utf8.decode(response.bodyBytes))['answer'] as String;
}
