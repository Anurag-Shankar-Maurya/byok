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
    // Add curated first-class providers if missing
    final extras = [
      _curated('openai', 'OpenAI', 'https://api.openai.com/v1', 'OpenAIAdapter'),
      _curated('anthropic', 'Anthropic', 'https://api.anthropic.com', 'AnthropicAdapter'),
      _curated('google-gemini', 'Google', 'https://generativelanguage.googleapis.com/v1beta', 'GeminiAdapter'),
      _curated('qwen', 'Qwen', 'https://dashscope-intl.aliyuncs.com/compatible-mode/v1', 'OpenAIAdapter'),
      _curated('mistral', 'Mistral', 'https://api.mistral.ai/v1', 'OpenAIAdapter'),
      _curated('groq', 'Groq', 'https://api.groq.com/openai/v1', 'OpenAIAdapter'),
      _curated('xai', 'xAI', 'https://api.x.ai/v1', 'OpenAIAdapter'),
      _curated('custom', 'Custom', '', 'OpenAIAdapter'),
    ];
    final bySlug = {for (final p in list) p.slug: p};
    for (final e in extras) {
      bySlug.putIfAbsent(e.slug, () => e);
    }
    final merged = bySlug.values.toList()
      ..sort((a, b) {
        // featured first
        final featured = ['openai', 'anthropic', 'qwen', 'mistral', 'google-gemini', 'groq', 'xai', 'custom'];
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
      ChatProvider(slug: slug, name: name, displayName: name, baseUrl: url, adapterName: adapter, pricingStrategy: 'openai_chat_completions');

  ChatProvider? bySlug(String slug) {
    for (final p in all) {
      if (p.slug == slug) return p;
    }
    return null;
  }

  List<ChatProvider> get featured =>
      all.where((p) => ['openai', 'anthropic', 'qwen', 'mistral', 'google-gemini', 'groq', 'xai', 'custom'].contains(p.slug)).toList();
}

class DefaultModels {
  // Curated default models per provider; user can extend later.
  static List<AiModel> initial() => [
        AiModel(id: 'qwen:qwen-code-flash', name: 'Qwen Code Flash', providerSlug: 'qwen', badge: 'FAST', price: '\$0.30 / 1M tokens'),
        AiModel(id: 'openai:gpt-4o', name: 'GPT-4o', providerSlug: 'openai', price: '\$2.50 / 1M tokens'),
        AiModel(id: 'openai:gpt-4o-mini', name: 'GPT-4o mini', providerSlug: 'openai', badge: 'FAST', price: '\$0.15 / 1M tokens'),
        AiModel(id: 'anthropic:claude-3-5-sonnet-latest', name: 'Claude 3.5 Sonnet', providerSlug: 'anthropic', badge: 'SMART', price: '\$3.00 / 1M tokens'),
        AiModel(id: 'anthropic:claude-3-haiku-20240307', name: 'Claude 3 Haiku', providerSlug: 'anthropic', badge: 'FAST', enabled: false),
        AiModel(id: 'qwen:qwen2.5-coder', name: 'Qwen 2.5 Coder', providerSlug: 'qwen', price: '\$0.20 / 1M tokens'),
        AiModel(id: 'mistral:mistral-large-latest', name: 'Mistral Large', providerSlug: 'mistral', enabled: false),
        AiModel(id: 'google-gemini:gemini-1.5-pro', name: 'Gemini 1.5 Pro', providerSlug: 'google-gemini', enabled: false),
      ];
}
