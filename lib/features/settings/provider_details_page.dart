import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../core/utils.dart';
import '../../data/models.dart';
import '../../data/adapters.dart';
import '../../data/provider_catalog.dart';
import '../../state/providers.dart';

class _SelectableModel {
  final String id;
  final String name;
  bool selected;
  _SelectableModel({required this.id, required this.name, required this.selected});
}

class ProviderDetailsPage extends ConsumerStatefulWidget {
  final String keyId;
  const ProviderDetailsPage({super.key, required this.keyId});
  @override
  ConsumerState<ProviderDetailsPage> createState() => _ProviderDetailsPageState();
}

class _ProviderDetailsPageState extends ConsumerState<ProviderDetailsPage> {
  ApiKey? _apiKey;
  final _labelCtrl = TextEditingController();
  final _modelSearchCtrl = TextEditingController();

  bool _loadingKey = true;
  bool? _keyValid;

  bool _loadingModels = false;
  bool _modelsFetched = false;
  List<_SelectableModel> _fetchedModels = [];

  @override
  void initState() {
    super.initState();
    _loadExistingKey();
  }

  Future<void> _loadExistingKey() async {
    final key = await ref.read(keyRepoProvider).getById(widget.keyId);
    if (key == null || !mounted) return;
    setState(() {
      _apiKey = key;
      _labelCtrl.text = key.label ?? '';
      _keyValid = key.status == KeyStatus.active ? true : null;
      _loadingKey = false;
    });
    _loadExistingModels(key);
    _fetchAndLoadModels(key);
  }

  void _loadExistingModels(ApiKey key) {
    final settings = ref.read(settingsProvider).asData?.value;
    if (settings != null) {
      final existingModels = settings.models.where((m) => m.keyId == key.id).toList();
      setState(() {
        _fetchedModels = existingModels
            .map((m) => _SelectableModel(
                id: m.id.replaceFirst('${key.id}:', ''),
                name: m.name,
                selected: m.enabled))
            .toList();
      });
    }
  }

  Future<void> _fetchAndLoadModels(ApiKey key) async {
    final catalog = ref.read(providerCatalogProvider).asData?.value;
    if (catalog == null) return;
    final p = catalog.bySlug(key.providerSlug);
    if (p == null) return;

    setState(() => _loadingModels = true);
    final url = key.baseUrl?.isNotEmpty == true ? key.baseUrl! : p.baseUrl;
    final models = await AdapterFactory.forProvider(p).fetchModels(key.key, url);
    if (!mounted) return;

    if (models.isEmpty && _fetchedModels.isNotEmpty) {
      setState(() {
        _loadingModels = false;
        _modelsFetched = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not refresh models list. Using offline cached models.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final settings = ref.read(settingsProvider).asData?.value;
    final enabledModelIds = settings?.models
        .where((m) => m.keyId == key.id)
        .map((m) => m.id.replaceFirst('${key.id}:', ''))
        .toSet() ?? {};

    setState(() {
      _loadingModels = false;
      _modelsFetched = true;
      _fetchedModels = models
          .map((m) => _SelectableModel(
              id: m.id,
              name: m.name,
              selected: enabledModelIds.contains(m.id)))
          .toList();
    });
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    _modelSearchCtrl.dispose();
    super.dispose();
  }


  Future<void> _save(ProviderCatalog cat) async {
    if (_apiKey == null) return;

    await ref.read(keysProvider.notifier).save(ApiKey(
          id: _apiKey!.id,
          providerSlug: _apiKey!.providerSlug,
          key: _apiKey!.key,
          label: _labelCtrl.text.trim().isEmpty ? null : _labelCtrl.text.trim(),
          status: _keyValid == true ? KeyStatus.active : KeyStatus.idle,
          baseUrl: _apiKey!.baseUrl,
        ));

    if (_fetchedModels.isNotEmpty) {
      final settings = ref.read(settingsProvider).asData?.value;
      if (settings != null) {
        final selected = _fetchedModels
            .where((m) => m.selected)
            .map((m) => AiModel(
                id: '${_apiKey!.id}:${m.id}',
                name: m.name,
                keyId: _apiKey!.id,
                providerSlug: _apiKey!.providerSlug,
                enabled: true))
            .toList();
        final existing = settings.models.where((m) => m.keyId != _apiKey!.id).toList();
        final currentDefault = settings.defaultModelId;
        final selectedIds = selected.map((m) => m.id).toSet();
        final newDefault = selectedIds.contains(currentDefault) ? currentDefault :
                          selected.isNotEmpty ? selected.first.id : settings.defaultModelId;
        await ref.read(settingsProvider.notifier).save(
            settings.copyWith(models: [...existing, ...selected], defaultModelId: newDefault));
      }
    }
    if (!mounted) return;
    context.pop();
  }

  List<_SelectableModel> get _filteredModels {
    final q = _modelSearchCtrl.text.trim();
    if (q.isEmpty) return _fetchedModels;
    return _fetchedModels
        .where((m) => m.name.fuzzyMatch(q) || m.id.fuzzyMatch(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(providerCatalogProvider).asData?.value;

    if (_loadingKey) {
      return Scaffold(
        backgroundColor: context.appColors.bg,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_apiKey == null || catalog == null) {
      return Scaffold(
        backgroundColor: context.appColors.bg,
        body: const Center(child: Text('Provider not found')),
      );
    }

    final p = catalog.bySlug(_apiKey!.providerSlug);
    final providerName = p?.displayName ?? _apiKey!.providerSlug;

    return Scaffold(
      backgroundColor: context.appColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              children: [
                ScreenHeader(title: providerName),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                    children: [
                      if (p != null) ...[
                        _buildProviderHeader(p),
                        const SizedBox(height: 24),
                      ],
                      _sectionLabel('API Key'),
                      const SizedBox(height: 8),
                      _keyDisplay(),
                      const SizedBox(height: 24),
                      _sectionLabel('Label (optional)'),
                      const SizedBox(height: 8),
                      _buildLabelField(),
                      const SizedBox(height: 24),
                      if (_loadingModels) ...[
                        Row(children: [
                          const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2)),
                          const SizedBox(width: 10),
                          Text('Fetching models…', style: AppText.caption()),
                        ]),
                      ] else if (_modelsFetched) ...[
                        _modelsSection(catalog),
                      ],
                    ],
                  ),
                ),
                _buildSaveButton(catalog),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProviderHeader(ChatProvider p) {
    final hasCustomUrl = _apiKey?.baseUrl?.isNotEmpty == true;
    final displayUrl = hasCustomUrl ? _apiKey!.baseUrl! : p.baseUrl;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.appColors.dividerSoft),
      ),
      child: Row(
        children: [
          ProviderDot(slug: p.slug, letter: p.letter, size: 48, radius: 14),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.displayName, style: AppText.medium(size: 18)),
                if (displayUrl.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    displayUrl,
                    style: AppText.mono(size: 12, color: context.appColors.textPlaceholder),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _keyDisplay() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _keyValid == true
              ? context.appColors.success
              : _keyValid == false
                  ? context.appColors.danger
                  : context.appColors.dividerSoft,
          width: _keyValid != null ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('API KEY', style: AppText.sectionLabel(color: context.appColors.textPlaceholder)),
                const SizedBox(height: 6),
                Text(
                  _apiKey!.masked,
                  style: AppText.mono(size: 14, color: context.appColors.textMuted),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (_keyValid == true)
            Icon(Icons.check_circle, color: context.appColors.success, size: 22)
          else if (_keyValid == false)
            Icon(Icons.cancel, color: context.appColors.danger, size: 22),
        ],
      ),
    );
  }

  Widget _modelsSection(ProviderCatalog cat) {
    final filtered = _filteredModels;
    final filteredAllSelected = filtered.every((m) => m.selected);
    final selectedCount = _fetchedModels.where((m) => m.selected).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Select Models'.toUpperCase(),
                style: AppText.sectionLabel(color: context.appColors.textPlaceholder),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _modelSearchBar(),
        const SizedBox(height: 12),
        Row(
          children: [
            GestureDetector(
              onTap: () {
                setState(() {
                  for (final m in filtered) {
                    m.selected = !filteredAllSelected;
                  }
                });
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, animation) =>
                        ScaleTransition(scale: animation, child: child),
                    child: Icon(
                      filteredAllSelected ? Icons.check_box : Icons.check_box_outline_blank,
                      key: ValueKey(filteredAllSelected),
                      size: 18,
                      color: filteredAllSelected ? context.appColors.accent : context.appColors.textPlaceholder,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    filteredAllSelected ? 'Deselect all' : 'Select all',
                    style: AppText.medium(size: 13, color: context.appColors.accent),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Text(
              '$selectedCount / ${_fetchedModels.length} selected',
              style: AppText.caption(color: context.appColors.textPlaceholder),
            ),
          ],
        ),
        const SizedBox(height: 12),
        CardBox(
          child: Column(
            children: [
              if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Text('No models match your search', style: AppText.caption()),
                  ),
                )
              else
                for (var i = 0; i < filtered.length; i++)
                  _ModelCheckRow(
                    model: filtered[i],
                    last: i == filtered.length - 1,
                    onChanged: (v) => setState(() => filtered[i].selected = v),
                  ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _modelSearchBar() {
    final matchCount = _filteredModels.length;
    final totalCount = _fetchedModels.length;
    final showCount = _modelSearchCtrl.text.isNotEmpty;

    return Container(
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
              controller: _modelSearchCtrl,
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
          if (_modelSearchCtrl.text.isNotEmpty)
            IconButton(
              icon: Icon(Icons.close, size: 18, color: context.appColors.textPlaceholder),
              onPressed: () => setState(() => _modelSearchCtrl.clear()),
            ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String s) => Text(s.toUpperCase(),
      style: AppText.medium(size: 13, color: context.appColors.textPlaceholder)
          .copyWith(letterSpacing: 0.78));

  Widget _buildLabelField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.appColors.dividerSoft),
      ),
      child: TextField(
        controller: _labelCtrl,
        style: AppText.body(size: 16),
        decoration: const InputDecoration(
          hintText: 'Personal · main account',
          border: InputBorder.none,
          isCollapsed: true,
          contentPadding: EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  Widget _buildSaveButton(ProviderCatalog cat) {
    final showSaveButton = _fetchedModels.any((m) => m.selected);
    if (!showSaveButton) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: GestureDetector(
        onTap: () => _save(cat),
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            color: context.appColors.accent,
            borderRadius: BorderRadius.circular(26),
            boxShadow: _keyValid == true
                ? context.appColors.accentGlow
                : null,
          ),
          alignment: Alignment.center,
          child: Text('Save',
              style: AppText.medium(size: 17, color: Colors.white)),
        ),
      ),
    );
  }
}

class _ModelCheckRow extends StatelessWidget {
  final _SelectableModel model;
  final bool last;
  final ValueChanged<bool> onChanged;
  const _ModelCheckRow({required this.model, required this.last, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!model.selected),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: last ? null : Border(bottom: BorderSide(color: context.appColors.dividerSofter)),
        ),
        child: Row(
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: Icon(
                model.selected ? Icons.check_box_outlined : Icons.check_box_outline_blank,
                key: ValueKey(model.selected),
                size: 20,
                color: model.selected
                    ? context.appColors.accent
                    : context.appColors.textPlaceholder,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(model.name, style: AppText.medium(size: 14)),
                  Text(
                    model.id,
                    style: AppText.mono(size: 11)
                        .copyWith(color: context.appColors.textPlaceholder),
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
