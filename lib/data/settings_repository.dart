import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

class AppSettings {
  final ThemeMode themeMode;
  final int accentIndex; // 0..5
  final double textScale;
  final String defaultModelId;
  final List<AiModel> models;
  final String systemPrompt;

  const AppSettings({
    this.themeMode = ThemeMode.light,
    this.accentIndex = 0,
    this.textScale = 1.0,
    this.defaultModelId = 'qwen:qwen-code-flash',
    this.models = const [],
    this.systemPrompt = 'You are a concise senior engineer.\nDefault to runnable code.\nWhen showing a command, prefer POSIX shell.\nIf a question is ambiguous, ask one clarifying question first.',
  });

  AppSettings copyWith({
    ThemeMode? themeMode,
    int? accentIndex,
    double? textScale,
    String? defaultModelId,
    List<AiModel>? models,
    String? systemPrompt,
  }) =>
      AppSettings(
        themeMode: themeMode ?? this.themeMode,
        accentIndex: accentIndex ?? this.accentIndex,
        textScale: textScale ?? this.textScale,
        defaultModelId: defaultModelId ?? this.defaultModelId,
        models: models ?? this.models,
        systemPrompt: systemPrompt ?? this.systemPrompt,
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
      defaultModelId: j['defaultModelId'] ?? 'qwen:qwen-code-flash',
      models: ((j['models'] as List?) ?? initialModels.map((m) => m.toJson()).toList())
          .map((e) => AiModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      systemPrompt: j['systemPrompt'] ?? const AppSettings().systemPrompt,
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
        'models': s.models.map((m) => m.toJson()).toList(),
      }),
    );
  }
}
