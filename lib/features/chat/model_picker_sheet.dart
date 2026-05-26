import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../core/utils.dart';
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
    final query = _searchCtrl.text.trim();
    final filtered = query.isEmpty
        ? models
        : models.where((m) => m.name.fuzzyMatch(query) || m.id.fuzzyMatch(query)).toList();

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
    final matchCount = grouped.values.fold<int>(0, (sum, list) => sum + list.length);
    final totalCount = enabled.length;
    final showCount = _searchCtrl.text.isNotEmpty;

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
                height: 48,
                decoration: BoxDecoration(
                  color: context.appColors.bg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: context.appColors.dividerSoft),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 14),
                    Icon(Icons.search, size: 20, color: context.appColors.textPlaceholder),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        style: AppText.body(size: 15),
                        decoration: InputDecoration(
                          hintText: 'Search models...',
                          hintStyle: AppText.caption(color: context.appColors.textPlaceholder),
                          border: InputBorder.none,
                          isCollapsed: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    if (showCount)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: context.appColors.accent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$matchCount/$totalCount',
                            style: AppText.medium(size: 11, color: context.appColors.accent),
                          ),
                        ),
                      ),
                    if (_searchCtrl.text.isNotEmpty)
                      IconButton(
                        icon: Icon(Icons.close, size: 18, color: context.appColors.textPlaceholder),
                        onPressed: () => setState(() => _searchCtrl.clear()),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: enabled.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: context.appColors.accent.withValues(alpha: 0.05),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                keys.isEmpty ? Icons.vpn_key_outlined : Icons.toggle_off_outlined,
                                size: 48,
                                color: context.appColors.accent,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              keys.isEmpty ? 'No Providers Added' : 'No Models Enabled',
                              style: AppText.medium(size: 18),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              keys.isEmpty
                                  ? 'Add a provider with your API key to start chatting.'
                                  : 'All models are currently disabled. Please enable models in settings.',
                              textAlign: TextAlign.center,
                              style: AppText.body(size: 14, color: context.appColors.textPlaceholder),
                            ),
                            const SizedBox(height: 24),
                            PrimaryPillButton(
                              label: keys.isEmpty ? 'Add Provider' : 'Configure Models',
                              icon: keys.isEmpty ? Icons.add : Icons.settings_outlined,
                              height: 48,
                              onTap: () {
                                Navigator.of(context).pop();
                                if (keys.isEmpty) {
                                  context.push('/settings/keys/add');
                                } else {
                                  context.push('/settings/models');
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    )
                  : grouped.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.search_off, size: 48, color: context.appColors.textPlaceholder),
                              const SizedBox(height: 12),
                              Text('No models match your search', style: AppText.body(color: context.appColors.textPlaceholder)),
                            ],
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
          border: isSelected
              ? Border(left: BorderSide(color: context.appColors.accent, width: 3.5))
              : null,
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
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: isSelected
                  ? Icon(Icons.check_circle,
                      key: const ValueKey('checked'),
                      size: 24,
                      color: context.appColors.accent)
                  : const SizedBox.shrink(),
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
