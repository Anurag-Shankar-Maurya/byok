import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../state/providers.dart';

class SettingsIndexPage extends ConsumerWidget {
  const SettingsIndexPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keys = ref.watch(keysProvider).asData?.value ?? [];
    final settings = ref.watch(settingsProvider).asData?.value;
    final enabled = settings?.models.where((m) => m.enabled).length ?? 0;

    return Scaffold(
      backgroundColor: context.appColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const ScreenHeader(title: 'Settings'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    children: [
                      CardBox(
                        padding: const EdgeInsets.all(18),
                        child: Row(
                          children: [
                            const ByokLogo(size: 56, radius: 16, glyphSize: 26),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Local device', style: AppText.medium(size: 18)),
                                  const SizedBox(height: 2),
                                  Text('${keys.length} keys · $enabled models available',
                                      style: AppText.caption()),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SectionLabel('Models & Providers'),
                      CardBox(
                        child: Column(
                          children: [
                            SettingsRow(icon: Symbols.key, label: 'API Providers', value: '${keys.length}', onTap: () => context.push('/settings/keys')),
                            SettingsRow(icon: Symbols.network_intelligence, label: 'Models', value: '$enabled', onTap: () => context.push('/settings/models')),
                            SettingsRow(
                              icon: Symbols.edit,
                              label: 'System prompt',
                              last: true,
                              enabled: settings?.systemPromptEnabled ?? true,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Switch(
                                    value: settings?.systemPromptEnabled ?? true,
                                    activeThumbColor: context.appColors.accent,
                                    onChanged: (enabled) async {
                                      final s = ref.read(settingsProvider).asData?.value;
                                      if (s != null) {
                                        await ref.read(settingsProvider.notifier).save(s.copyWith(systemPromptEnabled: enabled));
                                      }
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(Symbols.chevron_right, size: 22, color: context.appColors.textPlaceholder),
                                ],
                              ),
                              onTap: (settings?.systemPromptEnabled ?? true)
                                  ? () => context.push('/settings/system-prompt')
                                  : null,
                            ),
                          ],
                        ),
                      ),
                      const SectionLabel('App'),
                      CardBox(
                        child: Column(
                          children: [
                            SettingsRow(icon: Symbols.palette, label: 'Appearance', value: _themeName(settings?.themeMode ?? ThemeMode.light), onTap: () => context.push('/settings/appearance')),
                            SettingsRow(icon: Symbols.storage, label: 'Data & storage'),
                            SettingsRow(icon: Symbols.info, label: 'About', last: true, onTap: () => context.push('/settings/about')),
                          ],
                        ),
                      ),
                      const SectionLabel('Danger zone'),
                      CardBox(
                        child: SettingsRow(
                          icon: Symbols.delete,
                          label: 'Clear all chats',
                          danger: true,
                          last: true,
                          onTap: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (_) => AlertDialog(
                                title: const Text('Clear all chats?'),
                                content: const Text('This permanently deletes every chat on this device.'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                  TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Clear')),
                                ],
                              ),
                            );
                            if (ok == true) {
                              final list = ref.read(chatsProvider).asData?.value ?? [];
                              for (final c in list) {
                                await ref.read(chatsProvider.notifier).delete(c.id);
                              }
                            }
                          },
                        ),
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

  String _themeName(ThemeMode m) => switch (m) {
        ThemeMode.light => 'Light',
        ThemeMode.dark => 'Dark',
        ThemeMode.system => 'System',
      };
}
