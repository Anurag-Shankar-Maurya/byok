import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';
import '../../../core/tokens.dart';
import '../../../core/widgets.dart';
import '../../../data/models.dart';
import '../../../data/backup_engine.dart';
import '../../../data/settings_repository.dart';
import '../../../state/providers.dart';

enum ImportStatus { idle, loading, success, error }

class ImportDataPage extends ConsumerStatefulWidget {
  const ImportDataPage({super.key});

  @override
  ConsumerState<ImportDataPage> createState() => _ImportDataPageState();
}

class _ImportDataPageState extends ConsumerState<ImportDataPage> {
  ImportStatus _status = ImportStatus.idle;
  int _chatsImported = 0;
  String _errorMessage = '';

  void _import() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json', 'enc'],
      );

      if (result == null || result.files.isEmpty || result.files.single.path == null) {
        return; // User canceled
      }

      final file = File(result.files.single.path!);
      final contents = await file.readAsString();
      
      bool isEncrypted = false;
      try {
        final j = jsonDecode(contents);
        if (j is Map<String, dynamic> && j.containsKey('ciphertext') && j.containsKey('salt')) {
          isEncrypted = true;
        }
      } catch (_) {}

      String decryptedContents = contents;
      if (isEncrypted) {
        final password = await _promptPassphrase();
        if (password == null || password.isEmpty) {
          return; // Decryption cancelled or empty password
        }

        setState(() {
          _status = ImportStatus.loading;
        });

        try {
          decryptedContents = BackupEngine.decrypt(contents, password);
        } catch (e) {
          throw const FormatException('Incorrect passphrase or corrupted backup file.');
        }
      } else {
        setState(() {
          _status = ImportStatus.loading;
        });
      }

      final decoded = jsonDecode(decryptedContents) as Map<String, dynamic>;

      if (!decoded.containsKey('settings') || !decoded.containsKey('chats')) {
        throw const FormatException('Invalid backup format. Missing required data blocks.');
      }

      // 1. Process Chats
      final chatsRaw = decoded['chats'] as List<dynamic>? ?? [];
      final chatNotifier = ref.read(chatsProvider.notifier);
      int imported = 0;
      for (final raw in chatsRaw) {
        final chat = Chat.fromJson(raw as Map<String, dynamic>);
        await chatNotifier.upsert(chat);
        imported++;
      }

      // 2. Process Settings
      final settingsRaw = decoded['settings'] as Map<String, dynamic>? ?? {};
      final currentSettings = ref.read(settingsProvider).asData?.value ?? const AppSettings();

      final hasKeys = decoded.containsKey('keys');
      final newSettings = AppSettings(
        themeMode: ThemeMode.values.firstWhere(
          (m) => m.name == settingsRaw['themeMode'],
          orElse: () => currentSettings.themeMode,
        ),
        accentIndex: settingsRaw['accentIndex'] ?? currentSettings.accentIndex,
        textScale: (settingsRaw['textScale'] as num?)?.toDouble() ?? currentSettings.textScale,
        defaultModelId: hasKeys
            ? (settingsRaw['defaultModelId'] ?? currentSettings.defaultModelId)
            : currentSettings.defaultModelId,
        systemPrompt: settingsRaw['systemPrompt'] ?? currentSettings.systemPrompt,
        systemPromptEnabled: settingsRaw['systemPromptEnabled'] ?? currentSettings.systemPromptEnabled,
        models: hasKeys
            ? ((settingsRaw['models'] as List?)
                    ?.map((e) => AiModel.fromJson(e as Map<String, dynamic>))
                    .toList() ??
                currentSettings.models)
            : currentSettings.models,
        customPrompts: (settingsRaw['customPrompts'] as List?)
                ?.map((e) => CustomPrompt.fromJson(e as Map<String, dynamic>))
                .toList() ??
            currentSettings.customPrompts,
      );

      await ref.read(settingsProvider.notifier).save(newSettings);

      // 3. Process Keys
      if (decoded.containsKey('keys')) {
        final keysRaw = decoded['keys'] as List<dynamic>? ?? [];
        final keysNotifier = ref.read(keysProvider.notifier);
        for (final raw in keysRaw) {
          final key = ApiKey.fromJson(raw as Map<String, dynamic>);
          await keysNotifier.save(key);
        }
      }

      // Simulate a substantial loading state as requested (5 seconds total process time)
      await Future.delayed(const Duration(seconds: 5));

      if (!mounted) return;
      setState(() {
        _chatsImported = imported;
        _status = ImportStatus.success;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e is FormatException ? e.message : 'An unknown error occurred while reading the file.';
        _status = ImportStatus.error;
      });
    }
  }

  Future<String?> _promptPassphrase() {
    final completer = Completer<String?>();
    final controller = TextEditingController();
    bool showPassword = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('Enter Passphrase', style: AppText.bold(size: 18)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'This backup file is encrypted. Enter the passphrase to decrypt it.',
                style: AppText.body(size: 14, color: context.appColors.textMuted),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: context.appColors.bg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: context.appColors.dividerSoft),
                ),
                child: TextField(
                  controller: controller,
                  obscureText: !showPassword,
                  style: AppText.body(size: 15),
                  decoration: InputDecoration(
                    hintText: 'Passphrase',
                    hintStyle: AppText.caption(color: context.appColors.textPlaceholder),
                    border: InputBorder.none,
                    suffixIcon: IconButton(
                      icon: Icon(
                        showPassword ? Icons.visibility : Icons.visibility_off,
                        size: 20,
                        color: context.appColors.textPlaceholder,
                      ),
                      onPressed: () => setState(() => showPassword = !showPassword),
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                completer.complete(null);
              },
              child: Text('Cancel', style: AppText.medium(size: 14, color: context.appColors.textMuted)),
            ),
            TextButton(
              onPressed: () {
                final pass = controller.text.trim();
                Navigator.pop(ctx);
                completer.complete(pass);
              },
              child: Text('Decrypt', style: AppText.bold(size: 14, color: context.appColors.accent)),
            ),
          ],
        ),
      ),
    );

    return completer.future;
  }

  Widget _buildIdle() {
    return Column(
      key: const ValueKey('idle'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
    );
  }

  Widget _buildLoading() {
    return Column(
      key: const ValueKey('loading'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(height: 48),
        SizedBox(
          width: 64,
          height: 64,
          child: CircularProgressIndicator(
            strokeWidth: 4,
            color: context.appColors.accent,
            backgroundColor: context.appColors.dividerSoft,
          ),
        ),
        const SizedBox(height: 32),
        Text(
          'Restoring backup...',
          style: AppText.medium(size: 18),
        ),
        const SizedBox(height: 8),
        Text(
          'Please wait, do not close the app.',
          style: AppText.body(size: 14, color: context.appColors.textMuted),
        ),
      ],
    );
  }

  Widget _buildSuccess() {
    return Column(
      key: const ValueKey('success'),
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 32),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOutBack,
          builder: (context, val, child) {
            return Transform.scale(
              scale: val,
              child: child,
            );
          },
          child: Icon(Icons.check_circle_rounded, size: 84, color: context.appColors.accent),
        ),
        const SizedBox(height: 24),
        Text(
          'Restore complete!',
          style: AppText.hero(''),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          'Successfully restored $_chatsImported chats and your custom app settings.',
          style: AppText.body(size: 16, color: context.appColors.textMuted, h: 1.4),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 48),
        PrimaryPillButton(
          label: 'Done',
          icon: Icons.check,
          onTap: () => context.pop(),
        ),
      ],
    );
  }

  Widget _buildError() {
    return Column(
      key: const ValueKey('error'),
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 32),
        Icon(Icons.error_outline_rounded, size: 84, color: context.appColors.danger),
        const SizedBox(height: 24),
        Text(
          'Restore failed',
          style: AppText.hero(''),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          _errorMessage,
          style: AppText.body(size: 16, color: context.appColors.textMuted, h: 1.4),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 48),
        SecondaryPillButton(
          label: 'Try again',
          icon: Icons.refresh_rounded,
          onTap: () {
            setState(() {
              _status = ImportStatus.idle;
            });
          },
        ),
      ],
    );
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const ScreenHeader(title: 'Import backup'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 400),
                        switchInCurve: Curves.easeOut,
                        switchOutCurve: Curves.easeIn,
                        layoutBuilder: (currentChild, previousChildren) => Stack(
                          alignment: Alignment.topCenter,
                          children: <Widget>[
                            ...previousChildren,
                            ?currentChild,
                          ],
                        ),
                        child: () {
                          switch (_status) {
                            case ImportStatus.idle:
                              return _buildIdle();
                            case ImportStatus.loading:
                              return _buildLoading();
                            case ImportStatus.success:
                              return _buildSuccess();
                            case ImportStatus.error:
                              return _buildError();
                          }
                        }(),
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
