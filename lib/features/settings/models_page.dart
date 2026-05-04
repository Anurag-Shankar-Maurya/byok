import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../state/providers.dart';

class ModelsPage extends ConsumerStatefulWidget {
  const ModelsPage({super.key});
  @override
  ConsumerState<ModelsPage> createState() => _ModelsPageState();
}

class _ModelsPageState extends ConsumerState<ModelsPage> {
  final _searchCtrl = TextEditingController();
  bool _fuzzyMode = false;
  bool _searchVisible = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _fuzzyMatch(String text, String query) {
    int qi = 0;
    for (int i = 0; i < text.length && qi < query.length; i++) {
      if (text[i].toLowerCase() == query[qi].toLowerCase()) qi++;
    }
    return qi == query.length;
  }

  bool _matches(AiModel m) {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return true;
    if (_fuzzyMode) return _fuzzyMatch(m.name, q) || _fuzzyMatch(m.id, q);
    final ql = q.toLowerCase();
    return m.name.toLowerCase().contains(ql) || m.id.toLowerCase().contains(ql);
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

    return Scaffold(
      backgroundColor: context.appColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              children: [
                ScreenHeader(
                  title: 'Models',
                  actions: [
                    IconButton(
                      icon: Icon(
                        Symbols.search,
                        color: _searchVisible ? context.appColors.accent : context.appColors.textPlaceholder,
                      ),
                      onPressed: () {
                        setState(() {
                          _searchVisible = !_searchVisible;
                          if (!_searchVisible) {
                            _searchCtrl.clear();
                            _fuzzyMode = false;
                          }
                        });
                      },
                    ),
                  ],
                ),
                if (_searchVisible) _searchBar(context),
                Expanded(
                  child: availableModels.isEmpty
                      ? _emptyState(context, keys.isNotEmpty)
                      : grouped.isEmpty
                          ? Center(child: Text('No models match', style: AppText.caption()))
                          : ListView(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                              children: [
                                for (final entry in grouped.entries) ...[
                                  () {
                                    final keyId = entry.key;
                                    final apiKey = keys.where((k) => k.id == keyId).firstOrNull;
                                    final providerName = catalog?.bySlug(apiKey?.providerSlug ?? '')?.displayName
                                        ?? apiKey?.providerSlug ?? keyId;
                                    final label = apiKey?.label?.isNotEmpty == true ? apiKey!.label! : null;
                                    return _GroupHeader(
                                      providerSlug: apiKey?.providerSlug ?? '',
                                      models: entry.value,
                                      displayName: label ?? providerName,
                                      subtitle: label != null ? providerName : null,
                                      defaultModelId: settings.defaultModelId,
                                      onSelectAll: (selectAll) async {
                                        final updated = settings.models.map((m) {
                                          if (m.keyId != keyId) return m;
                                          return m.copyWith(enabled: selectAll);
                                        }).toList();
                                        await ref.read(settingsProvider.notifier).save(settings.copyWith(models: updated));
                                      },
                                    );
                                  }(),
                                  CardBox(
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
                                  ),
                                  const SizedBox(height: 8),
                                ],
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


  Widget _searchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Container(
        decoration: BoxDecoration(
          color: context.appColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.appColors.dividerSoft),
        ),
        child: Row(
          children: [
            const SizedBox(width: 12),
            Icon(Symbols.search, size: 18, color: context.appColors.textPlaceholder),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                autofocus: true,
                style: AppText.body(size: 14),
                decoration: InputDecoration(
                  hintText: 'Search models',
                  hintStyle: AppText.caption(),
                  border: InputBorder.none,
                  isCollapsed: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            GestureDetector(
              onTap: () => setState(() => _fuzzyMode = !_fuzzyMode),
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _fuzzyMode
                      ? context.appColors.accent.withValues(alpha: 0.15)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _fuzzyMode ? context.appColors.accent : context.appColors.dividerSoft,
                  ),
                ),
                child: Text(
                  'fuzzy',
                  style: AppText.medium(
                    size: 11,
                    color: _fuzzyMode ? context.appColors.accent : context.appColors.textPlaceholder,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }

  Widget _emptyState(BuildContext context, bool hasKeys) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Symbols.model_training, size: 48, color: context.appColors.textPlaceholder),
          const SizedBox(height: 12),
          Text('No models yet', style: AppText.medium(size: 16)),
          const SizedBox(height: 6),
          Text(
            hasKeys
                ? 'No models were fetched for your providers.\nRe-add a provider to fetch its models.'
                : 'Add a provider and its models will appear here.',
            style: AppText.caption(),
            textAlign: TextAlign.center,
          ),
        ],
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
  final ValueChanged<bool> onSelectAll;

  const _GroupHeader({
    required this.providerSlug,
    required this.displayName,
    this.subtitle,
    required this.models,
    required this.defaultModelId,
    required this.onSelectAll,
  });

  @override
  Widget build(BuildContext context) {
    final enabledCount = models.where((m) => m.enabled).length;
    final allEnabled = enabledCount == models.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
      child: Row(
        children: [
          ProviderDot(
            slug: providerSlug,
            letter: providerSlug.isNotEmpty ? providerSlug[0].toUpperCase() : '?',
            size: 22,
            radius: 6,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: AppText.medium(size: 13, color: context.appColors.textPlaceholder)
                      .copyWith(letterSpacing: 0.5),
                ),
                if (subtitle != null)
                  Text(subtitle!, style: AppText.caption()),
              ],
            ),
          ),
          Text('$enabledCount / ${models.length}',
              style: AppText.caption()),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => onSelectAll(!allEnabled),
            child: Text(
              allEnabled ? 'Disable all' : 'Enable all',
              style: AppText.medium(size: 12, color: context.appColors.accent),
            ),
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
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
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
                      Flexible(child: Text(model.name, style: AppText.medium(size: 15))),
                      if (isDefault) ...[
                        const SizedBox(width: 6),
                        StatusBadge(text: 'DEFAULT', bg: context.appColors.accent, fg: Colors.white),
                      ],
                      if (model.badge != null) ...[
                        const SizedBox(width: 6),
                        StatusBadge(text: model.badge!, bg: context.appColors.surface, fg: context.appColors.textPlaceholder),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(model.id, style: AppText.mono(size: 11).copyWith(color: context.appColors.textPlaceholder)),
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

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
