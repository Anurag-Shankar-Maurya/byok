import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../state/providers.dart';

void showModelPickerSheet(BuildContext context, {ValueChanged<AiModel>? onModelSelected}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => ModelPickerSheet(onModelSelected: onModelSelected),
  );
}

class ModelPickerSheet extends ConsumerWidget {
  final ValueChanged<AiModel>? onModelSelected;
  const ModelPickerSheet({super.key, this.onModelSelected});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider).asData?.value;
    final keys = ref.watch(keysProvider).asData?.value ?? [];
    if (settings == null) return const SizedBox.shrink();
    final enabled = settings.models.where((m) => m.enabled).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.4,
      minChildSize: 0.2,
      maxChildSize: 0.8,
      expand: false,
      builder: (context, scrollController) => Container(
        decoration: BoxDecoration(
          color: context.appColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            const BottomSheetHandle(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Row(
                children: [
                  Text('Choose a model', style: AppText.medium(size: 18)),
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      context.push('/settings/models');
                    },
                    child: Text('Manage', style: AppText.medium(size: 14, color: context.appColors.accent)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: enabled.length,
                itemBuilder: (context, index) {
                  final m = enabled[index];
                  return InkWell(
                    onTap: () async {
                      if (onModelSelected != null) {
                        onModelSelected!(m);
                      } else {
                        final s = settings.copyWith(defaultModelId: m.id);
                        await ref.read(settingsProvider.notifier).save(s);
                      }
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    child: Container(
                      color: m.id == settings.defaultModelId ? context.appColors.infoBg : null,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      child: Row(
                        children: [
                          ProviderDot(
                              slug: m.providerSlug,
                              letter: m.providerSlug.isNotEmpty ? m.providerSlug[0].toUpperCase() : '?',
                              size: 38),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(child: Text(m.name, style: AppText.medium(size: 15))),
                                    if (m.badge != null) ...[
                                      const SizedBox(width: 6),
                                      _ModelBadge(badge: m.badge!),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  () {
                                    final key = keys.where((k) => k.id == m.keyId).firstOrNull;
                                    final keyName = key?.label?.isNotEmpty == true ? key!.label! : m.providerSlug;
                                    return '$keyName${m.price != null ? ' · ${m.price}' : ''}';
                                  }(),
                                  style: AppText.caption(),
                                ),
                              ],
                            ),
                          ),
                          if (m.id == settings.defaultModelId)
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(color: context.appColors.accent, shape: BoxShape.circle),
                              alignment: Alignment.center,
                              child: const Icon(Icons.check, size: 14, color: Colors.white),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}

class _ModelBadge extends StatelessWidget {
  final String badge;
  const _ModelBadge({required this.badge});
  @override
  Widget build(BuildContext context) {
    final colors = badge == 'FAST'
        ? (context.appColors.warnBg, context.appColors.warnText)
        : (context.appColors.infoBg, context.appColors.infoText);
    return StatusBadge(text: badge, bg: colors.$1, fg: colors.$2);
  }
}
