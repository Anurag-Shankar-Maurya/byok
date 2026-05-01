import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../state/providers.dart';

class ApiKeysPage extends ConsumerWidget {
  const ApiKeysPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keys = ref.watch(keysProvider).asData?.value ?? [];
    final catalog = ref.watch(providerCatalogProvider).asData?.value;
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            const ScreenHeader(title: 'API Keys'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: AppColors.infoBg, borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      children: [
                        const Icon(Symbols.lock, size: 18, color: AppColors.infoText),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Keys are stored in your device keystore. They never leave this phone.',
                            style: AppText.body(size: 13, color: AppColors.infoText, h: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (keys.isEmpty)
                    CardBox(
                      padding: const EdgeInsets.all(20),
                      child: Center(child: Text('No keys yet. Add one to get started.', style: AppText.muted())),
                    )
                  else
                    CardBox(
                      child: Column(
                        children: [
                          for (var i = 0; i < keys.length; i++)
                            _KeyRow(
                              apiKey: keys[i],
                              providerName: catalog?.bySlug(keys[i].providerSlug)?.displayName ?? keys[i].providerSlug,
                              last: i == keys.length - 1,
                              onTap: () => context.push('/settings/keys/add?provider=${keys[i].providerSlug}'),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: PrimaryPillButton(
                label: 'Add a key',
                icon: Symbols.add,
                onTap: () => context.push('/settings/keys/add'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KeyRow extends StatelessWidget {
  final ApiKey apiKey;
  final String providerName;
  final bool last;
  final VoidCallback onTap;
  const _KeyRow({required this.apiKey, required this.providerName, this.last = false, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: AppColors.dividerSofter))),
        child: Row(
          children: [
            ProviderDot(slug: apiKey.providerSlug, letter: providerName.substring(0, 1).toUpperCase()),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: Text(providerName, style: AppText.medium(size: 16))),
                      const SizedBox(width: 8),
                      _statusBadge(apiKey.status),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(apiKey.masked, style: AppText.mono(size: 13, color: AppColors.textPlaceholder), overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            const Icon(Symbols.chevron_right, color: AppColors.textPlaceholder),
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(KeyStatus s) {
    return switch (s) {
      KeyStatus.active => const StatusBadge(text: 'Active', bg: AppColors.successBg, fg: AppColors.success),
      KeyStatus.error => const StatusBadge(text: 'Invalid', bg: AppColors.dangerBg, fg: AppColors.danger),
      KeyStatus.idle => const StatusBadge(text: 'Idle', bg: AppColors.bg, fg: AppColors.textPlaceholder),
    };
  }
}
