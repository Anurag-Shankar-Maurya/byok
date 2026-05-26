import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../core/utils.dart';
import '../../state/providers.dart';
import '../../data/models.dart';

class ModelsPage extends ConsumerStatefulWidget {
  const ModelsPage({super.key});
  @override
  ConsumerState<ModelsPage> createState() => _ModelsPageState();
}

class _ModelsPageState extends ConsumerState<ModelsPage> {
  final _searchCtrl = TextEditingController();
  final Set<String> _expandedGroupKeys = {};

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _matches(AiModel m) {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return true;
    return m.name.fuzzyMatch(q) || m.id.fuzzyMatch(q);
  }

  Map<String, List<AiModel>> _grouped(List<AiModel> models) {
    final map = <String, List<AiModel>>{};
    for (final m in models) {
      if (_matches(m)) map.putIfAbsent(m.keyId, () => []).add(m);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).asData?.value;
    final catalog = ref.watch(providerCatalogProvider).asData?.value;
    final keys = ref.watch(keysProvider).asData?.value ?? [];
    if (settings == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final addedKeyIds = keys.map((k) => k.id).toSet();
    final availableModels = settings.models.where((m) => addedKeyIds.contains(m.keyId)).toList();
    final grouped = _grouped(availableModels);
    final matchCount = grouped.values.fold<int>(0, (sum, list) => sum + list.length);
    final totalCount = availableModels.length;

    return Scaffold(
      backgroundColor: context.appColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              children: [
                const ScreenHeader(title: 'Models'),
                _searchBar(context, matchCount, totalCount),
                Expanded(
                  child: availableModels.isEmpty
                      ? _emptyState(context, keys.isNotEmpty)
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
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                              itemCount: grouped.length,
                              itemBuilder: (context, index) {
                                final entry = grouped.entries.elementAt(index);
                                final keyId = entry.key;
                                final apiKey = keys.where((k) => k.id == keyId).firstOrNull;
                                final providerName = catalog?.bySlug(apiKey?.providerSlug ?? '')?.displayName
                                    ?? apiKey?.providerSlug ?? keyId;
                                final label = apiKey?.label?.isNotEmpty == true ? apiKey!.label! : null;
                                final queryActive = _searchCtrl.text.trim().isNotEmpty;
                                final isExpanded = queryActive || _expandedGroupKeys.contains(keyId);

                                return Column(
                                  children: [
                                    _GroupHeader(
                                      providerSlug: apiKey?.providerSlug ?? '',
                                      models: entry.value,
                                      displayName: label ?? providerName,
                                      subtitle: label != null ? providerName : null,
                                      defaultModelId: settings.defaultModelId,
                                      isExpanded: isExpanded,
                                      onToggleExpand: () {
                                        setState(() {
                                          if (_expandedGroupKeys.contains(keyId)) {
                                            _expandedGroupKeys.remove(keyId);
                                          } else {
                                            _expandedGroupKeys.add(keyId);
                                          }
                                        });
                                      },
                                      onSelectAll: (selectAll) async {
                                        final updated = settings.models.map((m) {
                                          if (m.keyId != keyId) return m;
                                          return m.copyWith(enabled: selectAll);
                                        }).toList();
                                        await ref.read(settingsProvider.notifier).save(settings.copyWith(models: updated));
                                      },
                                    ),
                                    AnimatedSize(
                                      duration: const Duration(milliseconds: 300),
                                      curve: Curves.easeInOut,
                                      alignment: Alignment.topCenter,
                                      child: isExpanded
                                          ? CardBox(
                                              child: Column(
                                                children: [
                                                  for (var i = 0; i < entry.value.length; i++)
                                                    _ModelRow(
                                                      model: entry.value[i],
                                                      isDefault: entry.value[i].id == settings.defaultModelId,
                                                      last: i == entry.value.length - 1,
                                                      onToggle: (v) async {
                                                        final updated = settings.models
                                                            .map((m) => m.id == entry.value[i].id ? m.copyWith(enabled: v) : m)
                                                            .toList();
                                                        await ref.read(settingsProvider.notifier).save(settings.copyWith(models: updated));
                                                      },
                                                      onSetDefault: () async {
                                                        await ref.read(settingsProvider.notifier).save(
                                                            settings.copyWith(defaultModelId: entry.value[i].id));
                                                      },
                                                    ),
                                                ],
                                              ),
                                            )
                                          : const SizedBox.shrink(),
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _searchBar(BuildContext context, int matchCount, int totalCount) {
    final showCount = _searchCtrl.text.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: context.appColors.surface,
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
    );
  }

  Widget _emptyState(BuildContext context, bool hasKeys) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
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
                hasKeys ? Icons.smart_toy_outlined : Icons.vpn_key_outlined,
                size: 56,
                color: context.appColors.accent,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              hasKeys ? 'No Models Found' : 'Add Your First Provider',
              style: AppText.medium(size: 20, color: context.appColors.textPrimary),
            ),
            const SizedBox(height: 10),
            Text(
              hasKeys
                  ? 'No models were fetched for your active providers. Please try re-adding or updating your provider to load its models.'
                  : 'To start using AI models, add an API key provider from Google, OpenAI, Anthropic, or a custom endpoint.',
              textAlign: TextAlign.center,
              style: AppText.body(size: 14, color: context.appColors.textPlaceholder, h: 1.5),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: 220,
              child: PrimaryPillButton(
                label: hasKeys ? 'Go to Providers' : 'Get Started',
                icon: hasKeys ? Icons.arrow_forward : Icons.add,
                onTap: () {
                  if (hasKeys) {
                    context.push('/settings/keys');
                  } else {
                    context.push('/settings/keys/add');
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  final String providerSlug;
  final String displayName;
  final String? subtitle;
  final List<AiModel> models;
  final String? defaultModelId;
  final bool isExpanded;
  final VoidCallback onToggleExpand;
  final ValueChanged<bool> onSelectAll;

  const _GroupHeader({
    required this.providerSlug,
    required this.displayName,
    this.subtitle,
    required this.models,
    required this.defaultModelId,
    required this.isExpanded,
    required this.onToggleExpand,
    required this.onSelectAll,
  });

  @override
  Widget build(BuildContext context) {
    final enabledCount = models.where((m) => m.enabled).length;
    final allEnabled = enabledCount == models.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: onToggleExpand,
            behavior: HitTestBehavior.opaque,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ProviderDot(
                  slug: providerSlug,
                  letter: providerSlug.isNotEmpty ? providerSlug[0].toUpperCase() : '?',
                  size: 24,
                  radius: 7,
                ),
                const SizedBox(width: 8),
                AnimatedRotation(
                  turns: isExpanded ? 0.25 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: context.appColors.textPlaceholder,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: GestureDetector(
              onTap: onToggleExpand,
              behavior: HitTestBehavior.opaque,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    style: AppText.medium(size: 14, color: context.appColors.textPrimary)
                        .copyWith(letterSpacing: 0.3),
                  ),
                  if (subtitle != null)
                    Text(subtitle!, style: AppText.caption(color: context.appColors.textPlaceholder)),
                ],
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('$enabledCount / ${models.length} active',
                  style: AppText.caption(color: context.appColors.textPlaceholder)),
              const SizedBox(height: 2),
              GestureDetector(
                onTap: () => onSelectAll(!allEnabled),
                child: Text(
                  allEnabled ? 'Disable all' : 'Enable all',
                  style: AppText.medium(size: 12, color: context.appColors.accent),
                ),
              ),
            ],
          ),
        ],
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
  const _ModelRow({
    required this.model,
    this.isDefault = false,
    this.last = false,
    required this.onToggle,
    required this.onSetDefault,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onLongPress: onSetDefault,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          border: last ? null : Border(bottom: BorderSide(color: context.appColors.dividerSofter)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          model.name,
                          style: AppText.medium(size: 16, color: context.appColors.textPrimary),
                        ),
                      ),
                      if (isDefault) ...[
                        const SizedBox(width: 8),
                        StatusBadge(
                          text: 'DEFAULT',
                          bg: context.appColors.accent.withValues(alpha: 0.15),
                          fg: context.appColors.accent,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          model.id,
                          style: AppText.mono(size: 12, color: context.appColors.textPlaceholder),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (model.badge != null) ...[
                        const SizedBox(width: 8),
                        ModelBadge(badge: model.badge!),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Switch(
              value: model.enabled,
              onChanged: onToggle,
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
