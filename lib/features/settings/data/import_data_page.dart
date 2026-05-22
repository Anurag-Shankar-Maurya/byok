import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/tokens.dart';
import '../../../core/widgets.dart';
import '../../../data/models.dart';
import '../../../data/settings_repository.dart';
import '../../../state/providers.dart';

class ImportDataPage extends ConsumerStatefulWidget {
  const ImportDataPage({super.key});

  @override
  ConsumerState<ImportDataPage> createState() => _ImportDataPageState();
}

class _ImportDataPageState extends ConsumerState<ImportDataPage> {
  void _import() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result == null || result.files.isEmpty || result.files.single.path == null) {
        return;
      }

      final file = File(result.files.single.path!);
      final contents = await file.readAsString();
      final decoded = jsonDecode(contents) as Map<String, dynamic>;

      if (!decoded.containsKey('settings') || !decoded.containsKey('chats')) {
        throw const FormatException('Invalid backup format');
      }

      // 1. Process Chats
      final chatsRaw = decoded['chats'] as List<dynamic>? ?? [];
      final chatNotifier = ref.read(chatsProvider.notifier);
      int chatsImported = 0;
      for (final raw in chatsRaw) {
        final chat = Chat.fromJson(raw as Map<String, dynamic>);
        await chatNotifier.upsert(chat);
        chatsImported++;
      }

      // 2. Process Settings
      final settingsRaw = decoded['settings'] as Map<String, dynamic>? ?? {};
      final currentSettings = ref.read(settingsProvider).asData?.value ?? const AppSettings();

      final newSettings = AppSettings(
        themeMode: ThemeMode.values.firstWhere(
          (m) => m.name == settingsRaw['themeMode'],
          orElse: () => currentSettings.themeMode,
        ),
        accentIndex: settingsRaw['accentIndex'] ?? currentSettings.accentIndex,
        textScale: (settingsRaw['textScale'] as num?)?.toDouble() ?? currentSettings.textScale,
        defaultModelId: settingsRaw['defaultModelId'] ?? currentSettings.defaultModelId,
        systemPrompt: settingsRaw['systemPrompt'] ?? currentSettings.systemPrompt,
        systemPromptEnabled: settingsRaw['systemPromptEnabled'] ?? currentSettings.systemPromptEnabled,
        models: (settingsRaw['models'] as List?)
                ?.map((e) => AiModel.fromJson(e as Map<String, dynamic>))
                .toList() ??
            currentSettings.models,
        customPrompts: (settingsRaw['customPrompts'] as List?)
                ?.map((e) => CustomPrompt.fromJson(e as Map<String, dynamic>))
                .toList() ??
            currentSettings.customPrompts,
      );

      await ref.read(settingsProvider.notifier).save(newSettings);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Import complete: $chatsImported chats restored.', style: AppText.medium(size: 14, color: Colors.white)),
          backgroundColor: context.appColors.accent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to import backup.', style: AppText.medium(size: 14, color: Colors.white)),
          backgroundColor: context.appColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              children: [
                const ScreenHeader(title: 'Import backup'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: context.appColors.warnBg.withValues(alpha: 0.1),
                          border: Border.all(color: context.appColors.warnBg.withValues(alpha: 0.3)),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.warning_amber_rounded, color: context.appColors.warnText, size: 24),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Importing a backup will merge with your existing chats. If a chat ID conflicts, the imported version will overwrite the local one.',
                                style: AppText.body(size: 14, color: context.appColors.warnText, h: 1.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      SecondaryPillButton(
                        label: 'Select backup file',
                        icon: Icons.upload_file_outlined,
                        onTap: _import,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
