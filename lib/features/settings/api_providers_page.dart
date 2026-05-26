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
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                    children: [
                      // Premium Security & Privacy Banner
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: context.appColors.accent.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: context.appColors.accent.withValues(alpha: 0.15)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: context.appColors.accent.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.lock_outline, size: 20, color: context.appColors.accent),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Secure Device Keystore',
                                    style: AppText.medium(size: 14, color: context.appColors.textPrimary),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Your keys never leave this phone. They are stored locally using hardware-backed encryption.',
                                    style: AppText.body(size: 12, color: context.appColors.textMuted, h: 1.4),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      
                      if (keys.isEmpty) ...[
                        const SizedBox(height: 40),
                        // Aesthetic Empty State
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: context.appColors.accent.withValues(alpha: 0.04),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: context.appColors.accent.withValues(alpha: 0.08), width: 1.5),
                                ),
                                child: Icon(
                                  Icons.vpn_key_outlined,
                                  size: 56,
                                  color: context.appColors.accent,
                                ),
                              ),
                              const SizedBox(height: 24),
                              Text(
                                'Add your first provider',
                                style: AppText.medium(size: 20, color: context.appColors.textPrimary),
                              ),
                              const SizedBox(height: 10),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 24),
                                child: Text(
                                  'BYOK works with your own API keys. Add a key from Google, OpenAI, Anthropic, or a custom local server to start chatting.',
                                  textAlign: TextAlign.center,
                                  style: AppText.body(size: 14, color: context.appColors.textPlaceholder, h: 1.5),
                                ),
                              ),
                              const SizedBox(height: 32),
                              SizedBox(
                                width: 220,
                                child: PrimaryPillButton(
                                  label: 'Get Started',
                                  icon: Icons.add,
                                  onTap: () => context.push('/settings/keys/add'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        Text(
                          'CONFIGURED PROVIDERS',
                          style: AppText.sectionLabel(color: context.appColors.textPlaceholder),
                        ),
                        const SizedBox(height: 12),
                        CardBox(
                          padding: EdgeInsets.zero,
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
                    ],
                  ),
                ),
                if (keys.isNotEmpty)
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
        title: Text('Remove provider?', style: AppText.medium(size: 18)),
        content: Text(
          'This will also disable and delete all active models associated with this key.',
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
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          border: last ? null : Border(bottom: BorderSide(color: context.appColors.dividerSofter)),
        ),
        child: Row(
          children: [
            ProviderDot(slug: apiKey.providerSlug, letter: providerName.isNotEmpty ? providerName[0].toUpperCase() : '?', size: 40, radius: 11),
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
                  const SizedBox(height: 4),
                  if (hasLabel) ...[
                    Text(providerName,
                        style: AppText.caption(color: context.appColors.textPlaceholder)),
                    const SizedBox(height: 2),
                  ],
                  Text(
                    apiKey.masked,
                    style: AppText.mono(size: 13, color: context.appColors.textPlaceholder),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(Icons.delete_outline, size: 20, color: context.appColors.textPlaceholder),
              onPressed: onDelete,
              tooltip: 'Remove',
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right, size: 20, color: context.appColors.textPlaceholder),
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(BuildContext context, KeyStatus s) {
    return switch (s) {
      KeyStatus.active => StatusBadge(text: 'Active', bg: context.appColors.success.withValues(alpha: 0.08), fg: context.appColors.success),
      KeyStatus.error => StatusBadge(text: 'Invalid', bg: context.appColors.danger.withValues(alpha: 0.08), fg: context.appColors.danger),
      KeyStatus.idle => StatusBadge(text: 'Idle', bg: context.appColors.dividerSofter, fg: context.appColors.textPlaceholder),
    };
  }
}
