import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/tokens.dart';
import '../../../core/widgets.dart';
import '../../../state/providers.dart';

class ExportDataPage extends ConsumerStatefulWidget {
  const ExportDataPage({super.key});

  @override
  ConsumerState<ExportDataPage> createState() => _ExportDataPageState();
}

class _ExportDataPageState extends ConsumerState<ExportDataPage> {
  bool _exporting = false;

  void _export() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    
    try {
      final settings = ref.read(settingsProvider).asData?.value;
      final chats = ref.read(chatsProvider).asData?.value ?? [];
      
      if (settings != null) {
        final payload = {
          'version': 1,
          'settings': {
            'themeMode': settings.themeMode.name,
            'accentIndex': settings.accentIndex,
            'textScale': settings.textScale,
            'defaultModelId': settings.defaultModelId,
            'systemPrompt': settings.systemPrompt,
            'systemPromptEnabled': settings.systemPromptEnabled,
            'models': settings.models.map((m) => m.toJson()).toList(),
            'customPrompts': settings.customPrompts.map((m) => m.toJson()).toList(),
          },
          'chats': chats.map((c) => c.toJson()).toList(),
        };

        final jsonString = jsonEncode(payload);
        final dir = await getTemporaryDirectory();
        final date = DateTime.now().toIso8601String().split('T').first;
        final file = File('${dir.path}/byok_backup_$date.json');
        await file.writeAsString(jsonString);

        if (!mounted) return;
        
        // ignore: deprecated_member_use
        final result = await Share.shareXFiles(
          [XFile(file.path)], 
          subject: 'BYOK Backup',
        );

        if (mounted && result.status == ShareResultStatus.success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Backup exported successfully.', style: AppText.medium(size: 14, color: Colors.white)),
              backgroundColor: context.appColors.accent,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to export backup.', style: AppText.medium(size: 14, color: Colors.white)),
            backgroundColor: context.appColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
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
                const ScreenHeader(title: 'Export backup'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      Text(
                        'Export a secure .json file containing your chats and configurations. You can use this file to restore your data later.\n\nNote: For your security, your raw API keys are not included in this file.',
                        style: AppText.body(size: 15, color: context.appColors.textMuted, h: 1.4),
                      ),
                      const SizedBox(height: 24),
                      if (_exporting)
                        const Center(child: CircularProgressIndicator())
                      else
                        PrimaryPillButton(
                          label: 'Generate export file',
                          icon: Icons.file_download_outlined,
                          onTap: _export,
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
