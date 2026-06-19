import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/tokens.dart';
import '../../../core/widgets.dart';
import '../../../data/backup_engine.dart';
import '../../../state/providers.dart';

class ExportDataPage extends ConsumerStatefulWidget {
  const ExportDataPage({super.key});

  @override
  ConsumerState<ExportDataPage> createState() => _ExportDataPageState();
}

class _ExportDataPageState extends ConsumerState<ExportDataPage> {
  bool _exporting = false;
  bool _encryptBackup = false;
  bool _showPassword = false;
  final _passwordCtrl = TextEditingController();

  @override
  void dispose() {
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _export() async {
    if (_exporting) return;
    if (_encryptBackup && _passwordCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please enter a passphrase to encrypt the backup.', style: AppText.medium(size: 14, color: Colors.white)),
          backgroundColor: context.appColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _exporting = true);
    
    try {
      final settings = ref.read(settingsProvider).asData?.value;
      final chats = ref.read(chatsProvider).asData?.value ?? [];
      final keys = await ref.read(keyRepoProvider).list();
      
      if (settings != null) {
        final payload = {
          'version': 1,
          'settings': {
            'themeMode': settings.themeMode.name,
            'accentIndex': settings.accentIndex,
            'textScale': settings.textScale,
            if (_encryptBackup) 'defaultModelId': settings.defaultModelId,
            'systemPrompt': settings.systemPrompt,
            'systemPromptEnabled': settings.systemPromptEnabled,
            if (_encryptBackup) 'models': settings.models.map((m) => m.toJson()).toList(),
            'customPrompts': settings.customPrompts.map((m) => m.toJson()).toList(),
          },
          'chats': chats.map((c) => c.toJson()).toList(),
          if (_encryptBackup) 'keys': keys.map((k) => k.toJson()).toList(),
        };

        var jsonString = jsonEncode(payload);
        if (_encryptBackup) {
          jsonString = BackupEngine.encrypt(jsonString, _passwordCtrl.text.trim());
        }

        final dir = await getTemporaryDirectory();
        final date = DateTime.now().toIso8601String().split('T').first;
        final ext = _encryptBackup ? 'byok.enc' : 'json';
        final file = File('${dir.path}/byok_backup_$date.$ext');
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
                        _encryptBackup
                            ? 'Export a secure encrypted backup file containing your chats, configurations, and API keys. You can use this file to restore your data later with your passphrase.'
                            : 'Export a secure .json file containing your chats and configurations. You can use this file to restore your data later.\n\nNote: For your security, raw API keys are not included in plain backups.',
                        style: AppText.body(size: 15, color: context.appColors.textMuted, h: 1.4),
                      ),
                      const SizedBox(height: 24),
                      SwitchListTile.adaptive(
                        title: Text('Encrypt backup', style: AppText.medium(size: 15)),
                        subtitle: Text(
                          'Secure backup with a password. This allows exporting your API keys safely.',
                          style: AppText.caption(color: context.appColors.textMuted),
                        ),
                        value: _encryptBackup,
                        activeTrackColor: context.appColors.accent,
                        contentPadding: EdgeInsets.zero,
                        onChanged: (val) => setState(() => _encryptBackup = val),
                      ),
                      if (_encryptBackup) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: context.appColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: context.appColors.dividerSoft),
                          ),
                          child: TextField(
                            controller: _passwordCtrl,
                            obscureText: !_showPassword,
                            style: AppText.body(size: 15),
                            decoration: InputDecoration(
                              hintText: 'Passphrase (required)',
                              hintStyle: AppText.caption(color: context.appColors.textPlaceholder),
                              border: InputBorder.none,
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _showPassword ? Icons.visibility : Icons.visibility_off,
                                  size: 20,
                                  color: context.appColors.textPlaceholder,
                                ),
                                onPressed: () => setState(() => _showPassword = !_showPassword),
                              ),
                            ),
                          ),
                        ),
                      ],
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
