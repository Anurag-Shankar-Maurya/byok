import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../state/providers.dart';

void showModelPickerSheet(BuildContext context, {
  String? selectedModelId,
  ValueChanged<AiModel>? onModelSelected,
}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => ModelPickerSheet(
      selectedModelId: selectedModelId,
      onModelSelected: onModelSelected,
    ),
  );
}

class ModelPickerSheet extends ConsumerStatefulWidget {
  final String? selectedModelId;
  final ValueChanged<AiModel>? onModelSelected;
  const ModelPickerSheet({super.key, this.selectedModelId, this.onModelSelected});

  @override
  ConsumerState<ModelPickerSheet> createState() => _ModelPickerSheetState();
}

class _ModelPickerSheetState extends ConsumerState<ModelPickerSheet> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Map<String, List<AiModel>> _groupModels(List<AiModel> models) {
    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? models
        : models.where((m) => m.name.toLowerCase().contains(query) || m.id.toLowerCase().contains(query)).toList();

    final map = <String, List<AiModel>>{};
    for (final m in filtered) {
      map.putIfAbsent(m.keyId, () => []).add(m);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).asData?.value;
    final keys = ref.watch(keysProvider).asData?.value ?? [];
    if (settings == null) return const SizedBox.shrink();

    final activeModelId = widget.selectedModelId ?? settings.defaultModelId;
    final enabled = settings.models.where((m) => m.enabled).toList();
    final grouped = _groupModels(enabled);

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) => Container(
        decoration: BoxDecoration(
          color: context.appColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const BottomSheetHandle(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Row(
                children: [
                  Text('Choose a model', style: AppText.medium(size: 20)),
                  const Spacer(),
                  IconButton(
                    icon: Icon(Icons.settings_outlined, size: 22, color: context.appColors.textMuted),
                    onPressed: () {
                      Navigator.of(context).pop();
                      context.push('/settings/models');
                    },
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  color: context.appColors.bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TextField(
                  controller: _searchCtrl,
                  style: AppText.body(size: 15),
                  decoration: InputDecoration(
                    hintText: 'Search models...',
                    hintStyle: AppText.caption(color: context.appColors.textPlaceholder),
                    prefixIcon: Icon(Icons.search, size: 18, color: context.appColors.textPlaceholder),
                    border: InputBorder.none,
                    isCollapsed: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ),
            Expanded(
              child: grouped.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 60),
                        child: Text('No models match', style: AppText.caption()),
                      ),
                    )
                  : ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(0, 0, 0, 32),
                      itemCount: grouped.length,
                      itemBuilder: (context, index) {
                        final entry = grouped.entries.elementAt(index);
                        final keyId = entry.key;
                        final apiKey = keys.where((k) => k.id == keyId).firstOrNull;
                        final providerName = apiKey?.displayName ?? 'Provider';

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                              child: Text(
                                providerName.toUpperCase(),
                                style: AppText.sectionLabel(color: context.appColors.textPlaceholder),
                              ),
                            ),
                            for (final m in entry.value)
                              _ModelPickerRow(
                                model: m,
                                isSelected: m.id == activeModelId,
                                onTap: () async {
                                  if (widget.onModelSelected != null) {
                                    widget.onModelSelected!(m);
                                  } else {
                                    final s = settings.copyWith(defaultModelId: m.id);
                                    final settingsNotifier = ref.read(settingsProvider.notifier);
                                    await settingsNotifier.save(s);
                                  }
                                  if (context.mounted) Navigator.of(context).pop();
                                },
                              ),
                          ],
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

class _ModelPickerRow extends StatelessWidget {
  final AiModel model;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModelPickerRow({
    required this.model,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? context.appColors.accent.withValues(alpha: 0.08) : Colors.transparent,
        ),
        child: Row(
          children: [
            ProviderDot(
              slug: model.providerSlug,
              letter: model.providerSlug.isNotEmpty ? model.providerSlug[0].toUpperCase() : '?',
              size: 32,
              radius: 9,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          model.name,
                          style: AppText.medium(
                            size: 16,
                            color: isSelected ? context.appColors.accent : context.appColors.textPrimary,
                          ),
                        ),
                      ),
                      if (model.badge != null) ...[
                        const SizedBox(width: 8),
                        ModelBadge(badge: model.badge!),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    model.rawModelId,
                    style: AppText.mono(size: 12, color: context.appColors.textPlaceholder),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle, size: 24, color: context.appColors.accent),
          ],
        ),
      ),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
