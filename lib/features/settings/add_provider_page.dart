import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

class AddProviderPage extends ConsumerStatefulWidget {
  final String? initialKeyId; // non-null = edit mode
  final String? initialProviderSlug;
  const AddProviderPage({super.key, this.initialKeyId, this.initialProviderSlug});
  @override
  ConsumerState<AddProviderPage> createState() => _AddProviderPageState();
}

class _AddProviderPageState extends ConsumerState<AddProviderPage> {
  String? _keyId; // assigned on save (create) or loaded (edit)
  String? _slug;
  final _keyCtrl = TextEditingController();
  final _labelCtrl = TextEditingController();
  final _modelSearchCtrl = TextEditingController();
  Timer? _debounce;

  bool _validating = false;
  bool? _keyValid;

  bool _loadingModels = false;
  bool _modelsFetched = false;
  List<_SelectableModel> _fetchedModels = [];
  bool _fuzzySearch = false;

  bool get _isEditing => widget.initialKeyId != null;

  @override
  void initState() {
    super.initState();
    _slug = widget.initialProviderSlug ?? 'openai';
    if (_isEditing) _loadExistingKey();
  }

  Future<void> _loadExistingKey() async {
    final key = await ref.read(keyRepoProvider).getById(widget.initialKeyId!);
    if (key == null || !mounted) return;
    setState(() {
      _keyId = key.id;
      _slug = key.providerSlug;
      _keyCtrl.text = key.key;
      _labelCtrl.text = key.label ?? '';
      _keyValid = key.status == KeyStatus.active ? true : null;
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _keyCtrl.dispose();
    _labelCtrl.dispose();
    _modelSearchCtrl.dispose();
    super.dispose();
  }

  void _onKeyChanged(ProviderCatalog cat) {
    _debounce?.cancel();
    setState(() {
      _keyValid = null;
      _modelsFetched = false;
      _fetchedModels = [];
    });
    final text = _keyCtrl.text.trim();
    if (text.length < 6) return;
    _debounce = Timer(const Duration(milliseconds: 800), () => _autoTest(cat));
  }

  void _selectProvider(String slug) {
    _debounce?.cancel();
    setState(() {
      _slug = slug;
      _keyValid = null;
      _modelsFetched = false;
      _fetchedModels = [];
    });
    if (_keyCtrl.text.trim().length >= 6) {
      final catalog = ref.read(providerCatalogProvider).asData?.value;
      if (catalog != null) {
        _debounce = Timer(const Duration(milliseconds: 200), () => _autoTest(catalog));
      }
    }
  }

  Future<void> _autoTest(ProviderCatalog cat) async {
    final p = cat.bySlug(_slug!);
    if (p == null) return;
    setState(() => _validating = true);
    final ok = await AdapterFactory.forProvider(p).testKey(_keyCtrl.text.trim(), p.baseUrl);
    if (!mounted) return;
    setState(() {
      _validating = false;
      _keyValid = ok;
    });
    if (ok) _fetchModels(cat, p);
  }

  Future<void> _fetchModels(ProviderCatalog cat, ChatProvider p) async {
    setState(() => _loadingModels = true);
    final models = await AdapterFactory.forProvider(p).fetchModels(_keyCtrl.text.trim(), p.baseUrl);
    if (!mounted) return;

    if (models.isEmpty && _fetchedModels.isNotEmpty) {
      setState(() {
        _loadingModels = false;
        _modelsFetched = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not fetch models. Using offline cached models.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    } else if (models.isEmpty) {
      setState(() {
        _loadingModels = false;
        _modelsFetched = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not fetch models. Please check your internet connection.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _loadingModels = false;
      _modelsFetched = true;
      _fetchedModels = models
          .map((m) => _SelectableModel(id: m.id, name: m.name, selected: true))
          .toList();
    });
  }

  Future<void> _save(ProviderCatalog cat) async {
    if (_slug == null || _keyCtrl.text.isEmpty) return;
    final keyId = _keyId ?? _generateId();
    _keyId = keyId;
    final status = _keyValid == true ? KeyStatus.active : KeyStatus.idle;
    final keysNotifier = ref.read(keysProvider.notifier);
    await keysNotifier.save(ApiKey(
          id: keyId,
          providerSlug: _slug!,
          key: _keyCtrl.text.trim(),
          label: _labelCtrl.text.trim().isEmpty ? null : _labelCtrl.text.trim(),
          status: status,
        ));
    if (!mounted) return;
    if (_fetchedModels.isNotEmpty) {
      final settings = ref.read(settingsProvider).asData?.value;
      if (settings != null) {
        final selected = _fetchedModels
            .where((m) => m.selected)
            .map((m) => AiModel(id: '$keyId:${m.id}', name: m.name, keyId: keyId, providerSlug: _slug!, enabled: true))
            .toList();
        final existing = settings.models.where((m) => m.keyId != keyId).toList();
        final newDefault = selected.isNotEmpty && settings.defaultModelId.isEmpty ? selected.first.id : settings.defaultModelId;
        final settingsNotifier = ref.read(settingsProvider.notifier);
        await settingsNotifier.save(settings.copyWith(models: [...existing, ...selected], defaultModelId: newDefault));
      }
    }
    if (!mounted) return;
    context.pop();
  }

  String _generateId() {
    final now = DateTime.now().millisecondsSinceEpoch;
    final rand = now ^ now.hashCode;
    return rand.toRadixString(16).padLeft(12, '0');
  }

  List<_SelectableModel> get _filteredModels {
    final q = _modelSearchCtrl.text.trim();
    if (q.isEmpty) return _fetchedModels;
    if (_fuzzySearch) {
      return _fetchedModels.where((m) => m.name.fuzzyMatch(q)).toList();
    }
    return _fetchedModels.where((m) => m.name.toLowerCase().contains(q.toLowerCase())).toList();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(providerCatalogProvider).asData?.value;
    final canSave = _keyCtrl.text.isNotEmpty;

    return Scaffold(
      backgroundColor: context.appColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              children: [
                const ScreenHeader(title: 'Add a provider'),
                Expanded(
                  child: catalog == null
                      ? const Center(child: CircularProgressIndicator())
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                          children: [
                            _sectionLabel('Provider'),
                            const SizedBox(height: 12),
                            _providerGrid(catalog),
                            const SizedBox(height: 24),
                            _sectionLabel('API Key'),
                            const SizedBox(height: 8),
                            _keyField(catalog),
                            const SizedBox(height: 6),
                            Text(_helperFor(_slug!),
                                style: AppText.caption().copyWith(height: 1.4)),
                            const SizedBox(height: 24),
                            _sectionLabel('Label (optional)'),
                            const SizedBox(height: 8),
                            _labelField(),
                            if (_loadingModels) ...[
                              const SizedBox(height: 24),
                              Row(children: [
                                const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2)),
                                const SizedBox(width: 10),
                                Text('Fetching models…', style: AppText.caption()),
                              ]),
                            ],
                            if (_modelsFetched) ...[
                              const SizedBox(height: 28),
                              _modelsSection(catalog),
                            ],
                          ],
                        ),
                ),
                if (catalog != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    child: PrimaryPillButton(
                      label: 'Save',
                      height: 52,
                      onTap: canSave ? () => _save(catalog) : null,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _modelsSection(ProviderCatalog cat) {
    final p = cat.bySlug(_slug!);
    final providerName = p?.displayName ?? _slug!;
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
                'Models from $providerName'.toUpperCase(),
                style: AppText.sectionLabel(color: context.appColors.textPlaceholder),
              ),
            ),
            Text(
              '$selectedCount / ${_fetchedModels.length} selected',
              style: AppText.caption(color: context.appColors.textPlaceholder),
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
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: context.appColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: context.appColors.dividerSoft),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      filteredAllSelected ? Icons.check_box : Icons.check_box_outline_blank,
                      size: 18,
                      color: filteredAllSelected ? context.appColors.accent : context.appColors.textPlaceholder,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      filteredAllSelected ? 'Deselect all' : 'Select all',
                      style: AppText.medium(size: 13, color: context.appColors.textPrimary),
                    ),
                  ],
                ),
              ),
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
    return Row(
      children: [
        Expanded(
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
                if (_modelSearchCtrl.text.isNotEmpty)
                  IconButton(
                    icon: Icon(Icons.close, size: 18, color: context.appColors.textPlaceholder),
                    onPressed: () => setState(() => _modelSearchCtrl.clear()),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        _FuzzyToggle(
          active: _fuzzySearch,
          onTap: () => setState(() => _fuzzySearch = !_fuzzySearch),
        ),
      ],
    );
  }

  String _helperFor(String slug) => switch (slug) {
        'openai' => 'Find this in platform.openai.com → API Keys.',
        'anthropic' => 'Find this in console.anthropic.com → Settings → API Keys.',
        'google-gemini' => 'Find this in aistudio.google.com → Get API key.',
        'qwen' => 'Find this in dashscope.console.aliyun.com.',
        _ => 'Paste the key from the provider console.',
      };

  Widget _sectionLabel(String s) => Text(s.toUpperCase(),
      style: AppText.medium(size: 13, color: context.appColors.textPlaceholder)
          .copyWith(letterSpacing: 0.78));

  Widget _providerGrid(ProviderCatalog cat) {
    final featured = cat.featured.where((p) => p.isFromAsset).toList();
    final isLandscape = MediaQuery.orientationOf(context) == Orientation.landscape;
    return Column(
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isLandscape ? 6 : 4,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.9,
          ),
          itemCount: featured.length,
          itemBuilder: (context, i) {
            final p = featured[i];
            return _providerTile(p.slug, p.displayName, p.letter);
          },
        ),
        const SizedBox(height: 16),
        SecondaryPillButton(
          label: 'More providers (${cat.all.where((p) => p.isFromAsset).length})',
          icon: Icons.expand_more,
          height: 48,
          onTap: () async {
            final picked = await showModalBottomSheet<String>(
              context: context,
              isScrollControlled: true,
              builder: (_) => _AllProvidersSheet(catalog: cat),
            );
            if (picked != null) _selectProvider(picked);
          },
        ),
      ],
    );
  }

  Widget _providerTile(String slug, String name, String letter) {
    final selected = _slug == slug;
    return InkWell(
      onTap: () => _selectProvider(slug),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: selected ? context.appColors.accent.withValues(alpha: 0.05) : context.appColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? context.appColors.accent : context.appColors.dividerSoft,
            width: selected ? 2 : 1,
          ),
          boxShadow: selected ? [
            BoxShadow(
              color: context.appColors.accent.withValues(alpha: 0.15),
              blurRadius: 12,
              offset: const Offset(0, 4),
            )
          ] : null,
        ),
        padding: const EdgeInsets.all(10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ProviderDot(slug: slug, letter: letter, size: 36, radius: 10),
            const SizedBox(height: 8),
            Text(
              name,
              maxLines: 1,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: AppText.medium(
                size: 11,
                color: selected ? context.appColors.accent : context.appColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _keyField(ProviderCatalog cat) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
            child: TextField(
              controller: _keyCtrl,
              style: AppText.mono(size: 15),
              decoration: const InputDecoration(
                hintText: 'sk-…',
                border: InputBorder.none,
                isCollapsed: true,
                contentPadding: EdgeInsets.symmetric(vertical: 14),
              ),
              onChanged: (_) {
                setState(() {});
                _onKeyChanged(cat);
              },
            ),
          ),
          if (_validating)
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          else if (_keyValid == true)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 300),
              builder: (context, value, child) => Transform.scale(
                scale: value,
                child: Icon(Icons.check_circle, color: context.appColors.success, size: 22),
              ),
            )
          else if (_keyValid == false)
            Icon(Icons.cancel, color: context.appColors.danger, size: 22),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () async {
              final cd = await Clipboard.getData('text/plain');
              if (cd?.text != null) {
                _keyCtrl.text = cd!.text!.trim();
                setState(() {});
                _onKeyChanged(cat);
              }
            },
            child: Text('Paste', style: AppText.medium(size: 14, color: context.appColors.accent)),
          ),
        ],
      ),
    );
  }

  Widget _labelField() {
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
            Icon(
              model.selected ? Icons.check_box_outlined : Icons.check_box_outline_blank,
              size: 20,
              color: model.selected ? context.appColors.accent : context.appColors.textPlaceholder,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(model.name, style: AppText.medium(size: 14)),
                  Text(model.id, style: AppText.mono(size: 11).copyWith(color: context.appColors.textPlaceholder)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FuzzyToggle extends StatelessWidget {
  final bool active;
  final VoidCallback onTap;
  const _FuzzyToggle({required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active ? context.appColors.accent.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? context.appColors.accent : context.appColors.dividerSoft,
          ),
        ),
        child: Text(
          'fuzzy',
          style: AppText.medium(
            size: 11,
            color: active ? context.appColors.accent : context.appColors.textPlaceholder,
          ),
        ),
      ),
    );
  }
}

class _AllProvidersSheet extends StatefulWidget {
  final ProviderCatalog catalog;
  const _AllProvidersSheet({required this.catalog});
  @override
  State<_AllProvidersSheet> createState() => _AllProvidersSheetState();
}

class _AllProvidersSheetState extends State<_AllProvidersSheet> {
  final _q = TextEditingController();
  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.catalog.all
        .where((p) => p.isFromAsset && p.displayName.toLowerCase().contains(_q.text.toLowerCase()))
        .toList();
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      expand: false,
      builder: (_, scroll) => Container(
        decoration: BoxDecoration(
          color: context.appColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            const BottomSheetHandle(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: _q,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search providers',
                  prefixIcon: Icon(Icons.search, color: context.appColors.textPlaceholder),
                  filled: true,
                  fillColor: context.appColors.bg,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                controller: scroll,
                itemCount: items.length,
                itemBuilder: (_, i) {
                  final p = items[i];
                  return ListTile(
                    leading: ProviderDot(slug: p.slug, letter: p.letter),
                    title: Text(p.displayName),
                    subtitle: Text(p.baseUrl, style: AppText.caption()),
                    onTap: () => Navigator.pop(context, p.slug),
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
