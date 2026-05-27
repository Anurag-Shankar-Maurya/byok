import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

class CustomPrompt {
  final String id;
  final String title;
  final String prompt;

  const CustomPrompt({required this.id, required this.title, required this.prompt});

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'prompt': prompt};

  factory CustomPrompt.fromJson(Map<String, dynamic> j) => CustomPrompt(
        id: j['id'] ?? '',
        title: j['title'] ?? '',
        prompt: j['prompt'] ?? '',
      );
}

class AppSettings {
  final ThemeMode themeMode;
  final int accentIndex; // 0..5
  final double textScale;
  final String defaultModelId;
  final List<AiModel> models;
  final String systemPrompt;
  final bool systemPromptEnabled;
  final List<CustomPrompt> customPrompts;
  final bool onboarded;

  const AppSettings({
    this.themeMode = ThemeMode.light,
    this.accentIndex = 0,
    this.textScale = 1.0,
    this.defaultModelId = '',
    this.models = const [],
    this.systemPrompt = '',
    this.systemPromptEnabled = false,
    this.customPrompts = const [],
    this.onboarded = false,
  });

  AppSettings copyWith({
    ThemeMode? themeMode,
    int? accentIndex,
    double? textScale,
    String? defaultModelId,
    List<AiModel>? models,
    String? systemPrompt,
    bool? systemPromptEnabled,
    List<CustomPrompt>? customPrompts,
    bool? onboarded,
  }) =>
      AppSettings(
        themeMode: themeMode ?? this.themeMode,
        accentIndex: accentIndex ?? this.accentIndex,
        textScale: textScale ?? this.textScale,
        defaultModelId: defaultModelId ?? this.defaultModelId,
        models: models ?? this.models,
        systemPrompt: systemPrompt ?? this.systemPrompt,
        systemPromptEnabled: systemPromptEnabled ?? this.systemPromptEnabled,
        customPrompts: customPrompts ?? this.customPrompts,
        onboarded: onboarded ?? this.onboarded,
      );
}

class SettingsRepository {
  static const _k = 'app_settings_v1';

  Future<AppSettings> load(List<AiModel> initialModels) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_k);
    if (raw == null) return AppSettings(models: initialModels);
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return AppSettings(
      themeMode: ThemeMode.values.firstWhere((m) => m.name == j['themeMode'], orElse: () => ThemeMode.light),
      accentIndex: j['accentIndex'] ?? 0,
      textScale: (j['textScale'] as num?)?.toDouble() ?? 1.0,
      defaultModelId: j['defaultModelId'] ?? '',
      models: ((j['models'] as List?) ?? initialModels.map((m) => m.toJson()).toList())
          .map((e) => AiModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      systemPrompt: j['systemPrompt'] ?? const AppSettings().systemPrompt,
      systemPromptEnabled: j['systemPromptEnabled'] ?? false,
      customPrompts: (j['customPrompts'] as List?)?.map((e) => CustomPrompt.fromJson(e as Map<String, dynamic>)).toList() ?? [],
      onboarded: j['onboarded'] ?? false,
    );
  }

  Future<void> save(AppSettings s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _k,
      jsonEncode({
        'themeMode': s.themeMode.name,
        'accentIndex': s.accentIndex,
        'textScale': s.textScale,
        'defaultModelId': s.defaultModelId,
        'systemPrompt': s.systemPrompt,
        'systemPromptEnabled': s.systemPromptEnabled,
        'models': s.models.map((m) => m.toJson()).toList(),
        'customPrompts': s.customPrompts.map((m) => m.toJson()).toList(),
        'onboarded': s.onboarded,
      }),
    );
  }
}
