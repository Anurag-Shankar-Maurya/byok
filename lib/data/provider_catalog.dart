import 'dart:convert';
import 'package:flutter/services.dart';
import 'models.dart';

class ProviderCatalog {
  final List<ChatProvider> all;
  ProviderCatalog(this.all);

  static Future<ProviderCatalog> load() async {
    final raw = await rootBundle.loadString('assets/providers.json');
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final list = (j['data'] as List).map((e) => ChatProvider.fromJson(e as Map<String, dynamic>)).toList();
    // Add curated first-class providers if missing (marking as isFromAsset: false)
    final extras = [
      _curated('custom', 'Custom', '', 'OpenAIAdapter'),
      _curated('openai', 'OpenAI', 'https://api.openai.com/v1', 'OpenAIAdapter'),
      _curated('anthropic', 'Anthropic', 'https://api.anthropic.com', 'AnthropicAdapter'),
      _curated('google-gemini', 'Google', 'https://generativelanguage.googleapis.com/v1beta', 'GeminiAdapter'),
      _curated('qwen', 'Qwen', 'https://dashscope-intl.aliyuncs.com/compatible-mode/v1', 'OpenAIAdapter'),
      _curated('mistral', 'Mistral', 'https://api.mistral.ai/v1', 'OpenAIAdapter'),
      _curated('groq', 'Groq', 'https://api.groq.com/openai/v1', 'OpenAIAdapter'),
      _curated('xai', 'xAI', 'https://api.x.ai/v1', 'OpenAIAdapter'),
    ];
    final bySlug = {for (final p in list) p.slug: p};
    for (final e in extras) {
      bySlug.putIfAbsent(e.slug, () => e);
    }
    final merged = bySlug.values.toList()
      ..sort((a, b) {
        // featured first
        final featured = ['custom', 'openai', 'anthropic', 'qwen', 'mistral', 'google-gemini', 'groq', 'xai'];
        final ai = featured.indexOf(a.slug);
        final bi = featured.indexOf(b.slug);
        if (ai != -1 && bi != -1) return ai.compareTo(bi);
        if (ai != -1) return -1;
        if (bi != -1) return 1;
        return a.displayName.compareTo(b.displayName);
      });
    return ProviderCatalog(merged);
  }

  static ChatProvider _curated(String slug, String name, String url, String adapter) =>
      ChatProvider(
        slug: slug,
        name: name,
        displayName: name,
        baseUrl: url,
        adapterName: adapter,
        pricingStrategy: 'openai_chat_completions',
        isFromAsset: slug == 'custom',
      );

  ChatProvider? bySlug(String slug) {
    for (final p in all) {
      if (p.slug == slug) return p;
    }
    return null;
  }

  List<ChatProvider> get featured =>
      all.where((p) => ['custom', 'openai', 'anthropic', 'qwen', 'mistral', 'google-gemini', 'groq', 'xai'].contains(p.slug)).toList();
}

class DefaultModels {
  static List<AiModel> initial() => [];
}
