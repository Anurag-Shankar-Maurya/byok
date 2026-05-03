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
        {'role': m.role.name, 'content': m.content},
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
        final delta = (((j['choices'] as List?)?.firstOrNull as Map?)?['delta'] as Map?)?['content'];
        if (delta is String && delta.isNotEmpty) {
          yield ChatChunk(deltaText: delta);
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
          {'role': m.role == MessageRole.user ? 'user' : 'assistant', 'content': m.content},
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
          final t = (j['delta'] as Map?)?['text'];
          if (t is String) yield ChatChunk(deltaText: t);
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
            'parts': [{'text': m.content}],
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
        final parts = ((cands?.firstOrNull as Map?)?['content'] as Map?)?['parts'] as List?;
        final t = (parts?.firstOrNull as Map?)?['text'];
        if (t is String) yield ChatChunk(deltaText: t);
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
