import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'models.dart';

class ChatRequest {
  final String modelId;
  final String systemPrompt;
  final List<Message> messages;
  final String apiKey;
  final String baseUrl;
  final bool systemPromptEnabled;
  ChatRequest({
    required this.modelId,
    required this.systemPrompt,
    required this.messages,
    required this.apiKey,
    required this.baseUrl,
    this.systemPromptEnabled = true,
  });

  String get plainModel => modelId.contains(':') ? modelId.split(':').sublist(1).join(':') : modelId;
}

class FetchedModel {
  final String id;
  final String name;
  const FetchedModel({required this.id, required this.name});
}

abstract class ChatAdapter {
  Stream<ChatChunk> stream(ChatRequest req);
  Future<bool> testKey(String apiKey, String baseUrl);
  Future<List<FetchedModel>> fetchModels(String apiKey, String baseUrl);
}

class OpenAIAdapter implements ChatAdapter {
  @override
  Stream<ChatChunk> stream(ChatRequest req) async* {
    final url = Uri.parse('${req.baseUrl}/chat/completions');
    final messages = [
      if (req.systemPromptEnabled)
        {'role': 'system', 'content': req.systemPrompt},
      for (final m in req.messages.where((m) => m.role != MessageRole.error))
        {'role': m.role.name, 'content': _buildOpenAiContent(m)},
    ];
    final body = jsonEncode({
      'model': req.plainModel,
      'stream': true,
      'messages': messages,
    });
    final r = http.Request('POST', url)
      ..headers['Authorization'] = 'Bearer ${req.apiKey}'
      ..headers['Content-Type'] = 'application/json'
      ..body = body;
    final resp = await r.send();
    if (resp.statusCode != 200) {
      final err = await resp.stream.bytesToString();
      yield ChatChunk(statusCode: resp.statusCode, errorMessage: err, done: true);
      return;
    }
    await for (final line in resp.stream.transform(utf8.decoder).transform(const LineSplitter())) {
      final l = line.trim();
      if (!l.startsWith('data:')) continue;
      final payload = l.substring(5).trim();
      if (payload == '[DONE]') {
        yield ChatChunk(done: true);
        return;
      }
      try {
        final j = jsonDecode(payload) as Map<String, dynamic>;
        final delta = (((j['choices'] as List?)?.firstOrNull as Map?)?['delta'] as Map?);
        
        final reasoning = delta?['reasoning_content'];
        if (reasoning is String && reasoning.isNotEmpty) {
          yield ChatChunk(thinkingText: reasoning);
        }
        
        final content = delta?['content'];
        if (content is String && content.isNotEmpty) {
          yield ChatChunk(deltaText: content);
        }
      } catch (_) {}
    }
    yield ChatChunk(done: true);
  }

  @override
  Future<bool> testKey(String apiKey, String baseUrl) async {
    try {
      final r = await http.get(Uri.parse('$baseUrl/models'),
          headers: {'Authorization': 'Bearer $apiKey'});
      return r.statusCode >= 200 && r.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<FetchedModel>> fetchModels(String apiKey, String baseUrl) async {
    try {
      final r = await http.get(Uri.parse('$baseUrl/models'),
          headers: {'Authorization': 'Bearer $apiKey'});
      if (r.statusCode != 200) return [];
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      final data = j['data'] as List? ?? [];
      return data
          .map((e) => e as Map<String, dynamic>)
          .where((e) => e['id'] is String)
          .map((e) {
            final id = e['id'] as String;
            return FetchedModel(id: id, name: id);
          })
          .toList()
        ..sort((a, b) => a.id.compareTo(b.id));
    } catch (_) {
      return [];
  }
  }

  dynamic _buildOpenAiContent(Message m) {
    final textParts = m.parts.whereType<TextPart>().map((e) => e.text).join('\n');
    final images = m.parts.whereType<ImagePart>().toList();
    final files = m.parts.whereType<FilePart>().toList();

    var combinedText = textParts;
    for (final f in files) {
      try {
        final base64Data = f.uri.split('base64,').last;
        final rawText = utf8.decode(base64Decode(base64Data));
        combinedText += '\n\n[Attached Document: ${f.name}]\n"""\n$rawText\n"""';
      } catch (_) {}
    }

    if (images.isEmpty) {
      return combinedText;
    }

    final contentList = <Map<String, dynamic>>[
      if (combinedText.isNotEmpty) {'type': 'text', 'text': combinedText},
    ];

    for (final img in images) {
      contentList.add({
        'type': 'image_url',
        'image_url': {'url': img.uri},
      });
    }

    return contentList;
  }
}

class AnthropicAdapter implements ChatAdapter {
  @override
  Stream<ChatChunk> stream(ChatRequest req) async* {
    final url = Uri.parse('${req.baseUrl}/v1/messages');
    final bodyMap = {
      'model': req.plainModel,
      'max_tokens': 1024,
      'stream': true,
      'messages': [
        for (final m in req.messages.where((m) => m.role != MessageRole.error))
          {'role': m.role == MessageRole.user ? 'user' : 'assistant', 'content': _buildAnthropicContent(m)},
      ],
    };
    if (req.systemPromptEnabled) {
      bodyMap['system'] = req.systemPrompt;
    }
    final body = jsonEncode(bodyMap);
    final r = http.Request('POST', url)
      ..headers['x-api-key'] = req.apiKey
      ..headers['anthropic-version'] = '2023-06-01'
      ..headers['Content-Type'] = 'application/json'
      ..body = body;
    final resp = await r.send();
    if (resp.statusCode != 200) {
      yield ChatChunk(statusCode: resp.statusCode, errorMessage: await resp.stream.bytesToString(), done: true);
      return;
    }
    await for (final line in resp.stream.transform(utf8.decoder).transform(const LineSplitter())) {
      final l = line.trim();
      if (!l.startsWith('data:')) continue;
      final payload = l.substring(5).trim();
      try {
        final j = jsonDecode(payload) as Map<String, dynamic>;
        if (j['type'] == 'content_block_delta') {
          final delta = j['delta'] as Map?;
          if (delta?['type'] == 'thinking_delta') {
            final t = delta?['thinking'];
            if (t is String && t.isNotEmpty) yield ChatChunk(thinkingText: t);
          } else {
            final t = delta?['text'];
            if (t is String && t.isNotEmpty) yield ChatChunk(deltaText: t);
          }
        } else if (j['type'] == 'message_stop') {
          yield ChatChunk(done: true);
          return;
        }
      } catch (_) {}
    }
    yield ChatChunk(done: true);
  }

  @override
  Future<bool> testKey(String apiKey, String baseUrl) async {
    try {
      final r = await http.post(
        Uri.parse('$baseUrl/v1/messages'),
        headers: {
          'x-api-key': apiKey,
          'anthropic-version': '2023-06-01',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'claude-3-haiku-20240307',
          'max_tokens': 1,
          'messages': [
            {'role': 'user', 'content': 'hi'}
          ],
        }),
      );
      return r.statusCode >= 200 && r.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<FetchedModel>> fetchModels(String apiKey, String baseUrl) async {
    try {
      final r = await http.get(
        Uri.parse('$baseUrl/v1/models'),
        headers: {'x-api-key': apiKey, 'anthropic-version': '2023-06-01'},
      );
      if (r.statusCode != 200) return [];
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      final data = j['data'] as List? ?? [];
      return data
          .map((e) => e as Map<String, dynamic>)
          .where((e) => e['id'] is String)
          .map((e) {
            final id = e['id'] as String;
            final name = (e['display_name'] as String?) ?? id;
            return FetchedModel(id: id, name: name);
          })
          .toList()
        ..sort((a, b) => a.id.compareTo(b.id));
    } catch (_) {
      return [];
  }
  }

  dynamic _buildAnthropicContent(Message m) {
    final textParts = m.parts.whereType<TextPart>().map((e) => e.text).join('\n');
    final images = m.parts.whereType<ImagePart>().toList();
    final files = m.parts.whereType<FilePart>().toList();

    var combinedText = textParts;
    for (final f in files) {
      try {
        final base64Data = f.uri.split('base64,').last;
        final rawText = utf8.decode(base64Decode(base64Data));
        combinedText += '\n\n[Attached Document: ${f.name}]\n"""\n$rawText\n"""';
      } catch (_) {}
    }

    if (images.isEmpty) {
      return combinedText;
    }

    final contentList = <Map<String, dynamic>>[
      if (combinedText.isNotEmpty) {'type': 'text', 'text': combinedText},
    ];

    for (final img in images) {
      try {
        final parts = img.uri.split(';base64,');
        final mimeType = parts.first.split(':').last;
        final base64Data = parts.last;
        contentList.add({
          'type': 'image',
          'source': {
            'type': 'base64',
            'media_type': mimeType,
            'data': base64Data,
          }
        });
      } catch (_) {}
    }

    return contentList;
  }
}

class GeminiAdapter implements ChatAdapter {
  @override
  Stream<ChatChunk> stream(ChatRequest req) async* {
    final url = Uri.parse('${req.baseUrl}/models/${req.plainModel}:streamGenerateContent?alt=sse&key=${req.apiKey}');
    final bodyMap = <String, dynamic>{
      'contents': [
        for (final m in req.messages.where((m) => m.role != MessageRole.error))
          {
            'role': m.role == MessageRole.user ? 'user' : 'model',
            'parts': _buildGeminiParts(m),
          },
      ],
    };
    if (req.systemPromptEnabled) {
      bodyMap['systemInstruction'] = {
        'parts': [{'text': req.systemPrompt}],
      };
    }
    final body = jsonEncode(bodyMap);
    final r = http.Request('POST', url)
      ..headers['Content-Type'] = 'application/json'
      ..body = body;
    final resp = await r.send();
    if (resp.statusCode != 200) {
      yield ChatChunk(statusCode: resp.statusCode, errorMessage: await resp.stream.bytesToString(), done: true);
      return;
    }
    await for (final line in resp.stream.transform(utf8.decoder).transform(const LineSplitter())) {
      final l = line.trim();
      if (!l.startsWith('data:')) continue;
      final payload = l.substring(5).trim();
      try {
        final j = jsonDecode(payload) as Map<String, dynamic>;
        final cands = j['candidates'] as List?;
        if (cands != null && cands.isNotEmpty) {
          final parts = (cands.first as Map)['content']?['parts'] as List?;
          if (parts != null) {
            for (final part in parts) {
              if (part is Map) {
                final thought = part['thought'];
                final text = part['text'];
                
                if (thought is String && thought.isNotEmpty) {
                  yield ChatChunk(thinkingText: thought);
                } else if (thought == true && text is String && text.isNotEmpty) {
                  yield ChatChunk(thinkingText: text);
                } else if (text is String && text.isNotEmpty) {
                  yield ChatChunk(deltaText: text);
                }
              }
            }
          }
        }
      } catch (_) {}
    }
    yield ChatChunk(done: true);
  }

  @override
  Future<bool> testKey(String apiKey, String baseUrl) async {
    try {
      final r = await http.get(Uri.parse('$baseUrl/models?key=$apiKey'));
      return r.statusCode >= 200 && r.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<FetchedModel>> fetchModels(String apiKey, String baseUrl) async {
    try {
      final r = await http.get(Uri.parse('$baseUrl/models?key=$apiKey'));
      if (r.statusCode != 200) return [];
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      final models = j['models'] as List? ?? [];
      return models
          .map((e) => e as Map<String, dynamic>)
          .where((e) => e['name'] is String)
          .map((e) {
            final rawName = e['name'] as String;
            final id = rawName.startsWith('models/') ? rawName.substring(7) : rawName;
            final name = (e['displayName'] as String?) ?? id;
            return FetchedModel(id: id, name: name);
          })
          .toList()
        ..sort((a, b) => a.id.compareTo(b.id));
    } catch (_) {
      return [];
  }
  }

  List<Map<String, dynamic>> _buildGeminiParts(Message m) {
    final textParts = m.parts.whereType<TextPart>().map((e) => e.text).join('\n');
    final images = m.parts.whereType<ImagePart>().toList();
    final files = m.parts.whereType<FilePart>().toList();

    var combinedText = textParts;
    for (final f in files) {
      try {
        final base64Data = f.uri.split('base64,').last;
        final rawText = utf8.decode(base64Decode(base64Data));
        combinedText += '\n\n[Attached Document: ${f.name}]\n"""\n$rawText\n"""';
      } catch (_) {}
    }

    final partsList = <Map<String, dynamic>>[
      if (combinedText.isNotEmpty) {'text': combinedText},
    ];

    for (final img in images) {
      try {
        final parts = img.uri.split(';base64,');
        final mimeType = parts.first.split(':').last;
        final base64Data = parts.last;
        partsList.add({
          'inlineData': {
            'mimeType': mimeType,
            'data': base64Data,
          }
        });
      } catch (_) {}
    }

    return partsList;
  }
}

class AdapterFactory {
  static ChatAdapter forProvider(ChatProvider p) {
    switch (p.adapterName) {
      case 'AnthropicAdapter':
        return AnthropicAdapter();
      case 'GeminiAdapter':
        return GeminiAdapter();
      default:
        return OpenAIAdapter();
    }
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
