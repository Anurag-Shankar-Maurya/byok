import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../state/providers.dart';

class DataStoragePage extends ConsumerWidget {
  const DataStoragePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: context.appColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const ScreenHeader(title: 'Data & storage'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    children: [
                      const SectionLabel('Local Data'),
                      CardBox(
                        child: Column(
                          children: [
                            SettingsRow(
                              icon: Icons.pie_chart_outline,
                              label: 'Storage usage',
                              onTap: () => context.push('/settings/data/usage'),
                            ),
                            SettingsRow(
                              icon: Icons.upload_file_outlined,
                              label: 'Export backup',
                              onTap: () => context.push('/settings/data/export'),
                            ),
                            SettingsRow(
                              icon: Icons.download_outlined,
                              label: 'Import backup',
                              last: true,
                              onTap: () => context.push('/settings/data/import'),
                            ),
                          ],
                        ),
                      ),
                      const SectionLabel('Danger zone'),
                      CardBox(
                        child: SettingsRow(
                          icon: Icons.delete_forever_outlined,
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
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('All chats cleared.', style: AppText.medium(size: 14, color: Colors.white)),
                                    backgroundColor: context.appColors.danger,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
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
}
