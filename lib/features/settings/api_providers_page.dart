import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../state/providers.dart';
import '../../data/models.dart';

class ApiProvidersPage extends ConsumerWidget {
  const ApiProvidersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keys = ref.watch(keysProvider).asData?.value ?? [];
    final catalog = ref.watch(providerCatalogProvider).asData?.value;
    return Scaffold(
      backgroundColor: context.appColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              children: [
                const ScreenHeader(title: 'API Providers'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: context.appColors.infoBg, borderRadius: BorderRadius.circular(12)),
                        child: Row(
                          children: [
                            Icon(Icons.lock_outline, size: 18, color: context.appColors.infoText),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Keys are stored in your device keystore. They never leave this phone.',
                                style: AppText.body(size: 13, color: context.appColors.infoText, h: 1.4),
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
                                  onTap: () => context.push('/settings/keys/details/${keys[i].id}'),
                                  onDelete: () => _confirmDelete(context, ref, keys[i]),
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
                    label: 'Add a provider',
                    icon: Icons.add,
                    onTap: () => context.push('/settings/keys/add'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref, ApiKey key) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: context.appColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Remove key?', style: AppText.medium(size: 17)),
        content: Text(
          'This will also remove all models associated with this key.',
          style: AppText.body(size: 14, h: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: AppText.medium(size: 14, color: context.appColors.textPlaceholder)),
          ),
          TextButton(
            onPressed: () async {
              final keysNotifier = ref.read(keysProvider.notifier);
              final settingsNotifier = ref.read(settingsProvider.notifier);
              final settings = ref.read(settingsProvider).asData?.value;
              Navigator.pop(context);
              await keysNotifier.delete(key.id);
              if (settings != null) {
                final updatedModels = settings.models.where((m) => m.keyId != key.id).toList();
                final newDefault = updatedModels.isNotEmpty ? updatedModels.first.id : '';
                final updatedDefault = updatedModels.any((m) => m.id == settings.defaultModelId)
                    ? settings.defaultModelId
                    : newDefault;
                await settingsNotifier.save(
                    settings.copyWith(models: updatedModels, defaultModelId: updatedDefault));
              }
            },
            child: Text('Remove', style: AppText.medium(size: 14, color: context.appColors.danger)),
          ),
        ],
      ),
    );
  }
}

class _KeyRow extends StatelessWidget {
  final ApiKey apiKey;
  final String providerName;
  final bool last;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  const _KeyRow({
    required this.apiKey,
    required this.providerName,
    this.last = false,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final hasLabel = apiKey.label?.isNotEmpty == true;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
            border: last ? null : Border(bottom: BorderSide(color: context.appColors.dividerSofter))),
        child: Row(
          children: [
            ProviderDot(slug: apiKey.providerSlug, letter: providerName[0].toUpperCase()),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          hasLabel ? apiKey.label! : providerName,
                          style: AppText.medium(size: 16),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _statusBadge(context, apiKey.status),
                    ],
                  ),
                  const SizedBox(height: 2),
                  if (hasLabel)
                    Text(providerName,
                        style: AppText.caption().copyWith(color: context.appColors.textPlaceholder)),
                  Text(apiKey.masked,
                      style: AppText.mono(size: 13, color: context.appColors.textPlaceholder),
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            IconButton(
              icon: Icon(Icons.delete_outline, size: 20, color: context.appColors.textPlaceholder),
              onPressed: onDelete,
              tooltip: 'Remove',
            ),
            Icon(Icons.chevron_right, color: context.appColors.textPlaceholder),
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(BuildContext context, KeyStatus s) {
    return switch (s) {
      KeyStatus.active => StatusBadge(text: 'Active', bg: context.appColors.successBg, fg: context.appColors.success),
      KeyStatus.error => StatusBadge(text: 'Invalid', bg: context.appColors.dangerBg, fg: context.appColors.danger),
      KeyStatus.idle => StatusBadge(text: 'Idle', bg: context.appColors.bg, fg: context.appColors.textPlaceholder),
    };
  }
}
