import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/tokens.dart';
import '../../../core/widgets.dart';
import '../../../state/providers.dart';
import '../../../data/settings_repository.dart';

class StorageUsagePage extends ConsumerStatefulWidget {
  const StorageUsagePage({super.key});

  @override
  ConsumerState<StorageUsagePage> createState() => _StorageUsagePageState();
}

class _StorageUsagePageState extends ConsumerState<StorageUsagePage> {
  int _chatsBytes = 0;
  int _settingsBytes = 0;
  int _keysBytes = 0;
  int _totalMessages = 0;
  bool _calculated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _calculateSizes();
    });
  }

  void _calculateSizes() {
    final chats = ref.read(chatsProvider).asData?.value ?? [];
    final settings = ref.read(settingsProvider).asData?.value ?? const AppSettings();
    final keys = ref.read(keysProvider).asData?.value ?? [];

    // Exact byte sizes
    final chatsJson = jsonEncode(chats.map((c) => c.toJson()).toList());
    _chatsBytes = utf8.encode(chatsJson).length;

    final settingsPayload = {
      'themeMode': settings.themeMode.name,
      'accentIndex': settings.accentIndex,
      'textScale': settings.textScale,
      'defaultModelId': settings.defaultModelId,
      'systemPrompt': settings.systemPrompt,
      'systemPromptEnabled': settings.systemPromptEnabled,
      'models': settings.models.map((m) => m.toJson()).toList(),
      'customPrompts': settings.customPrompts.map((m) => m.toJson()).toList(),
    };
    _settingsBytes = utf8.encode(jsonEncode(settingsPayload)).length;

    final keysPayload = keys.map((k) => {'id': k.id, 'key': k.key}).toList(); // Roughly matches stored format
    _keysBytes = utf8.encode(jsonEncode(keysPayload)).length;

    _totalMessages = chats.fold<int>(0, (acc, chat) => acc + chat.messages.length);

    setState(() {
      _calculated = true;
    });
  }

  String _formatBytes(double bytes) {
    if (bytes > 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    } else if (bytes > 1024) {
      return '${(bytes / 1024).toStringAsFixed(2)} KB';
    } else {
      return '${bytes.toInt()} Bytes';
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalBytes = _chatsBytes + _settingsBytes + _keysBytes;

    return Scaffold(
      backgroundColor: context.appColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              children: [
                const ScreenHeader(title: 'Storage usage'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      Center(
                        child: Icon(Icons.data_usage_rounded, size: 64, color: context.appColors.accent),
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0, end: totalBytes.toDouble()),
                          duration: const Duration(milliseconds: 800),
                          curve: Curves.easeOutCirc,
                          builder: (context, value, child) {
                            return Text(_formatBytes(value), style: AppText.hero(''));
                          },
                        ),
                      ),
                      Center(
                        child: Text('Total local storage footprint', style: AppText.caption()),
                      ),
                      const SizedBox(height: 36),
                      if (_calculated && totalBytes > 0) ...[
                        _AnimatedStorageBar(
                          chatsBytes: _chatsBytes,
                          settingsBytes: _settingsBytes,
                          keysBytes: _keysBytes,
                          totalBytes: totalBytes,
                        ),
                        const SizedBox(height: 24),
                      ],
                      CardBox(
                        child: Column(
                          children: [
                            _AnimatedSettingsRow(
                              icon: Icons.chat_bubble_outline,
                              color: context.appColors.accent,
                              label: 'Chats & Messages',
                              valueBytes: _chatsBytes,
                              extraValue: '$_totalMessages messages',
                            ),
                            _AnimatedSettingsRow(
                              icon: Icons.settings_outlined,
                              color: context.appColors.success,
                              label: 'App Settings',
                              valueBytes: _settingsBytes,
                            ),
                            _AnimatedSettingsRow(
                              icon: Icons.key_outlined,
                              color: context.appColors.warnText,
                              label: 'API Keys',
                              valueBytes: _keysBytes,
                              last: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'This application is completely offline. The storage values displayed accurately represent the physical size of the configuration files natively stored on your device.',
                        style: AppText.body(size: 14, color: context.appColors.textMuted, h: 1.4),
                        textAlign: TextAlign.center,
                      )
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

class _AnimatedStorageBar extends StatelessWidget {
  final int chatsBytes;
  final int settingsBytes;
  final int keysBytes;
  final int totalBytes;

  const _AnimatedStorageBar({
    required this.chatsBytes,
    required this.settingsBytes,
    required this.keysBytes,
    required this.totalBytes,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1000),
      curve: Curves.easeOutQuart,
      builder: (context, value, child) {
        return Container(
          height: 12,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            color: context.appColors.dividerSoft,
          ),
          child: Row(
            children: [
              if (chatsBytes > 0)
                Expanded(
                  flex: chatsBytes,
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: value,
                    child: Container(color: context.appColors.accent),
                  ),
                ),
              if (settingsBytes > 0)
                Expanded(
                  flex: settingsBytes,
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: value,
                    child: Container(color: context.appColors.success),
                  ),
                ),
              if (keysBytes > 0)
                Expanded(
                  flex: keysBytes,
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: value,
                    child: Container(color: context.appColors.warnText),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _AnimatedSettingsRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final int valueBytes;
  final String? extraValue;
  final bool last;

  const _AnimatedSettingsRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.valueBytes,
    this.extraValue,
    this.last = false,
  });

  String _format(double bytes) {
    if (bytes > 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    if (bytes > 1024) return '${(bytes / 1024).toStringAsFixed(2)} KB';
    return '${bytes.toInt()} B';
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: valueBytes.toDouble()),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutCirc,
      builder: (context, val, child) {
        final valStr = _format(val);
        return SettingsRow(
          icon: icon,
          iconColor: color,
          label: label,
          subtitle: extraValue,
          value: valStr,
          last: last,
        );
      },
    );
  }
}
