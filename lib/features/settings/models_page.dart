import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../state/providers.dart';

class ModelsPage extends ConsumerWidget {
  const ModelsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider).asData?.value;
    if (settings == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final defaultModel = settings.models.where((m) => m.id == settings.defaultModelId).firstOrNull;
    final available = settings.models.where((m) => m.id != settings.defaultModelId).toList();

    return Scaffold(
      backgroundColor: context.appColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            const ScreenHeader(title: 'Models'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  const SectionLabel('Default for new chats'),
                  if (defaultModel != null)
                    CardBox(
                      child: _ModelRow(model: defaultModel, isDefault: true, last: true,
                          onToggle: (_) {}, onSetDefault: () {}),
                    ),
                  const SectionLabel('Available · models'),
                  CardBox(
                    child: Column(
                      children: [
                        for (var i = 0; i < available.length; i++)
                          _ModelRow(
                            model: available[i],
                            last: i == available.length - 1,
                            onToggle: (v) async {
                              final updated = settings.models
                                  .map((m) => m.id == available[i].id ? m.copyWith(enabled: v) : m)
                                  .toList();
                              await ref.read(settingsProvider.notifier).save(settings.copyWith(models: updated));
                            },
                            onSetDefault: () async {
                              await ref.read(settingsProvider.notifier).save(settings.copyWith(defaultModelId: available[i].id));
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModelRow extends StatelessWidget {
  final AiModel model;
  final bool isDefault;
  final bool last;
  final ValueChanged<bool> onToggle;
  final VoidCallback onSetDefault;
  const _ModelRow({required this.model, this.isDefault = false, this.last = false, required this.onToggle, required this.onSetDefault});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onLongPress: onSetDefault,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          border: last ? null : Border(bottom: BorderSide(color: context.appColors.dividerSofter)),
        ),
        child: Row(
          children: [
            ProviderDot(slug: model.providerSlug, letter: model.providerSlug.substring(0, 1).toUpperCase()),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: Text(model.name, style: AppText.medium(size: 15))),
                      if (isDefault) ...[
                        const SizedBox(width: 6),
                        StatusBadge(text: 'DEFAULT', bg: context.appColors.accent, fg: Colors.white),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text('${model.providerSlug}${model.badge != null ? ' · ${model.badge}' : ''}',
                      style: AppText.caption()),
                ],
              ),
            ),
            Switch(
              value: model.enabled,
              activeThumbColor: context.appColors.accent,
              onChanged: onToggle,
            ),
          ],
        ),
      ),
    );
  }
}

extension _F<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
