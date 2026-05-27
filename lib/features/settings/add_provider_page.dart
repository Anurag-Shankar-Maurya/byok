import 'dart:async';
import 'dart:math';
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

class _AddProviderPageState extends ConsumerState<AddProviderPage>
    with TickerProviderStateMixin {
  // ── Data state ──────────────────────────────────────────────────────────
  String? _keyId;
  String? _slug;
  final _keyCtrl = TextEditingController();
  final _labelCtrl = TextEditingController();
  final _modelSearchCtrl = TextEditingController();
  final _providerSearchCtrl = TextEditingController();
  final _baseUrlCtrl = TextEditingController();
  Timer? _debounce;

  bool _validating = false;
  bool? _keyValid;

  bool _loadingModels = false;
  bool _modelsFetched = false;
  List<_SelectableModel> _fetchedModels = [];

  // ── UI state ────────────────────────────────────────────────────────────
  bool _providerExpanded = true;
  bool _showAllProviders = false;
  bool _saving = false;
  int _shakeCount = 0;

  // ── Animation ───────────────────────────────────────────────────────────
  late AnimationController _pulseCtrl;

  bool get _isEditing => widget.initialKeyId != null;

  int get _currentStep {
    if (_slug == null) return 0;
    if (_keyValid != true) return 1;
    return 2;
  }

  // ── Lifecycle ───────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    if (_isEditing) {
      _providerExpanded = false;
      _loadExistingKey();
    } else if (widget.initialProviderSlug != null) {
      _slug = widget.initialProviderSlug;
      _providerExpanded = false;
    }
  }

  Future<void> _loadExistingKey() async {
    final key = await ref.read(keyRepoProvider).getById(widget.initialKeyId!);
    if (key == null || !mounted) return;
    setState(() {
      _keyId = key.id;
      _slug = key.providerSlug;
      _keyCtrl.text = key.key;
      _labelCtrl.text = key.label ?? '';
      _baseUrlCtrl.text = key.baseUrl ?? '';
      _keyValid = key.status == KeyStatus.active ? true : null;
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _pulseCtrl.dispose();
    _keyCtrl.dispose();
    _labelCtrl.dispose();
    _modelSearchCtrl.dispose();
    _providerSearchCtrl.dispose();
    _baseUrlCtrl.dispose();
    super.dispose();
  }

  // ── Business logic ──────────────────────────────────────────────────────

  void _onKeyChanged(ProviderCatalog cat) {
    _debounce?.cancel();
    setState(() {
      _keyValid = null;
      _modelsFetched = false;
      _fetchedModels = [];
    });
    final text = _keyCtrl.text.trim();
    if (text.length < 6) return;
    if (_slug == 'custom' && _baseUrlCtrl.text.trim().isEmpty) return;
    _debounce = Timer(const Duration(milliseconds: 800), () => _autoTest(cat));
  }

  void _selectProvider(String slug) {
    _debounce?.cancel();
    setState(() {
      _slug = slug;
      _keyValid = null;
      _modelsFetched = false;
      _fetchedModels = [];
      _providerExpanded = false;
      _showAllProviders = false;
      _providerSearchCtrl.clear();
      if (slug != 'custom') {
        _baseUrlCtrl.clear();
      }
    });
  }

  Future<void> _autoTest(ProviderCatalog cat) async {
    final p = cat.bySlug(_slug!);
    if (p == null) return;
    setState(() => _validating = true);
    _pulseCtrl.repeat(reverse: true);
    final url = _slug == 'custom' ? _baseUrlCtrl.text.trim() : p.baseUrl;
    final ok = await AdapterFactory.forProvider(p).testKey(_keyCtrl.text.trim(), url);
    if (!mounted) return;
    _pulseCtrl.stop();
    _pulseCtrl.reset();
    setState(() {
      _validating = false;
      _keyValid = ok;
      if (!ok) _shakeCount++;
    });
    if (ok) _fetchModels(cat, p);
  }

  Future<void> _fetchModels(ProviderCatalog cat, ChatProvider p) async {
    setState(() => _loadingModels = true);
    final url = _slug == 'custom' ? _baseUrlCtrl.text.trim() : p.baseUrl;
    final models = await AdapterFactory.forProvider(p).fetchModels(_keyCtrl.text.trim(), url);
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
    if (_slug == null || _keyCtrl.text.isEmpty || _saving) return;
    setState(() => _saving = true);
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
          baseUrl: _slug == 'custom' ? _baseUrlCtrl.text.trim() : null,
        ));
    if (!mounted) return;
    final settings = ref.read(settingsProvider).asData?.value;
    if (settings != null) {
      final selected = _fetchedModels
          .where((m) => m.selected)
          .map((m) => AiModel(id: '$keyId:${m.id}', name: m.name, keyId: keyId, providerSlug: _slug!, enabled: true))
          .toList();
      final existing = settings.models.where((m) => m.keyId != keyId).toList();
      final newDefault = selected.isNotEmpty && settings.defaultModelId.isEmpty ? selected.first.id : settings.defaultModelId;
      final settingsNotifier = ref.read(settingsProvider.notifier);
      await settingsNotifier.save(settings.copyWith(
        models: _fetchedModels.isNotEmpty ? [...existing, ...selected] : null,
        defaultModelId: _fetchedModels.isNotEmpty ? newDefault : null,
        onboarded: true,
      ));
    }
    if (!mounted) return;
    setState(() => _saving = false);
    context.pop();
  }

  String _generateId() {
    final now = DateTime.now().millisecondsSinceEpoch;
    final rand = now ^ now.hashCode;
    return rand.toRadixString(16).padLeft(12, '0');
  }

  // ── Helpers ─────────────────────────────────────────────────────────────

  List<_SelectableModel> get _filteredModels {
    final q = _modelSearchCtrl.text.trim();
    if (q.isEmpty) return _fetchedModels;
    return _fetchedModels.where((m) => m.name.fuzzyMatch(q) || m.id.fuzzyMatch(q)).toList();
  }

  List<ChatProvider> _filterProviders(List<ChatProvider> all) {
    final q = _providerSearchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all.where((p) =>
        p.displayName.toLowerCase().contains(q) ||
        p.slug.toLowerCase().contains(q)).toList();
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

  // ═══════════════════════════════════════════════════════════════════════
  // ── BUILD ─────────────────────────────────────────────────────────────
  // ═══════════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(providerCatalogProvider).asData?.value;

    return Scaffold(
      backgroundColor: context.appColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              children: [
                ScreenHeader(title: _isEditing ? 'Edit Provider' : 'Add a Provider'),
                _buildStepIndicator(),
                Expanded(
                  child: catalog == null
                      ? const Center(child: CircularProgressIndicator())
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                          children: [
                            // ① Provider section
                            AnimatedSize(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                              alignment: Alignment.topCenter,
                              child: _providerExpanded
                                  ? _buildProviderGrid(catalog)
                                  : (_slug != null
                                      ? _buildSelectedProviderChip(catalog)
                                      : const SizedBox.shrink()),
                            ),

                            // ② Key section
                            AnimatedSize(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                              alignment: Alignment.topCenter,
                              child: _slug != null && !_providerExpanded
                                  ? _buildKeySection(catalog)
                                  : const SizedBox.shrink(),
                            ),

                            // Fetching models indicator
                            AnimatedSize(
                              duration: const Duration(milliseconds: 200),
                              child: _loadingModels
                                  ? Padding(
                                      padding: const EdgeInsets.only(top: 24),
                                      child: Row(children: [
                                        const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(strokeWidth: 2)),
                                        const SizedBox(width: 10),
                                        Text('Fetching models…', style: AppText.caption()),
                                      ]),
                                    )
                                  : const SizedBox.shrink(),
                            ),

                            // ③ Models section
                            AnimatedSize(
                              duration: const Duration(milliseconds: 400),
                              curve: Curves.easeInOut,
                              alignment: Alignment.topCenter,
                              child: _keyValid == true && _modelsFetched && !_providerExpanded
                                  ? _buildModelsSection(catalog)
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                ),
                if (catalog != null && _slug != null && !_providerExpanded && _fetchedModels.any((m) => m.selected))
                  _buildSaveButton(catalog),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // ── STEP INDICATOR ────────────────────────────────────────────────────
  // ═══════════════════════════════════════════════════════════════════════

  Widget _buildStepIndicator() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 4, 40, 16),
      child: Column(
        children: [
          Row(
            children: [
              _stepDot(0),
              Expanded(child: _stepLine(0)),
              _stepDot(1),
              Expanded(child: _stepLine(1)),
              _stepDot(2),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                width: 56,
                child: Text('Provider',
                    textAlign: TextAlign.center, style: _stepLabelStyle(0)),
              ),
              const Spacer(),
              SizedBox(
                width: 56,
                child: Text('API Key',
                    textAlign: TextAlign.center, style: _stepLabelStyle(1)),
              ),
              const Spacer(),
              SizedBox(
                width: 56,
                child: Text('Models',
                    textAlign: TextAlign.center, style: _stepLabelStyle(2)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stepDot(int index) {
    final isCompleted = _currentStep > index;
    final isActive = _currentStep == index;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isCompleted ? context.appColors.accent : Colors.transparent,
        border: Border.all(
          color: isCompleted || isActive
              ? context.appColors.accent
              : context.appColors.dividerSoft,
          width: 2,
        ),
      ),
      child: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: isCompleted
              ? const Icon(Icons.check, key: ValueKey('check'), size: 16, color: Colors.white)
              : Text(
                  '${index + 1}',
                  key: ValueKey('num_$index'),
                  style: AppText.medium(
                    size: 12,
                    color: isActive
                        ? context.appColors.accent
                        : context.appColors.textPlaceholder,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _stepLine(int afterIndex) {
    final completed = _currentStep > afterIndex;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        height: 2,
        decoration: BoxDecoration(
          color: completed ? context.appColors.accent : context.appColors.dividerSoft,
          borderRadius: BorderRadius.circular(1),
        ),
      ),
    );
  }

  TextStyle _stepLabelStyle(int index) {
    final isActive = _currentStep == index;
    final isCompleted = _currentStep > index;
    return AppText.medium(
      size: 11,
      color: isActive || isCompleted
          ? context.appColors.textPrimary
          : context.appColors.textPlaceholder,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // ── PROVIDER SECTION ──────────────────────────────────────────────────
  // ═══════════════════════════════════════════════════════════════════════

  Widget _buildSelectedProviderChip(ProviderCatalog cat) {
    final p = cat.bySlug(_slug!);
    if (p == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: () => setState(() => _providerExpanded = true),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: context.appColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.appColors.accent.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              ProviderDot(slug: p.slug, letter: p.letter, size: 32, radius: 9),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('PROVIDER',
                        style: AppText.sectionLabel(color: context.appColors.textPlaceholder)
                            .copyWith(fontSize: 10)),
                    const SizedBox(height: 2),
                    Text(p.displayName, style: AppText.medium(size: 16)),
                  ],
                ),
              ),
              Text('Change', style: AppText.medium(size: 13, color: context.appColors.accent)),
              const SizedBox(width: 4),
              Icon(Icons.unfold_more, size: 18, color: context.appColors.accent),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProviderGrid(ProviderCatalog cat) {
    final allProviders = cat.all.where((p) => p.isFromAsset).toList();
    final featured = cat.featured.where((p) => p.isFromAsset).toList();
    final displayProviders = _showAllProviders ? _filterProviders(allProviders) : featured;
    final isLandscape = MediaQuery.orientationOf(context) == Orientation.landscape;
    final columns = isLandscape ? 5 : 3;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('Provider'),
        const SizedBox(height: 4),
        Text('Choose your AI provider',
            style: AppText.body(size: 13, color: context.appColors.textPlaceholder)),
        const SizedBox(height: 16),
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: _showAllProviders
              ? Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildProviderSearchField(),
                )
              : const SizedBox.shrink(),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 0.85,
          ),
          itemCount: displayProviders.length,
          itemBuilder: (context, i) {
            final p = displayProviders[i];
            return _providerTile(p.slug, p.displayName, p.letter);
          },
        ),
        const SizedBox(height: 14),
        Center(
          child: GestureDetector(
            onTap: () => setState(() {
              _showAllProviders = !_showAllProviders;
              if (!_showAllProviders) _providerSearchCtrl.clear();
            }),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: context.appColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: context.appColors.dividerSoft),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _showAllProviders ? Icons.expand_less : Icons.expand_more,
                    size: 18,
                    color: context.appColors.textPlaceholder,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _showAllProviders
                        ? 'Show less'
                        : 'All providers (${allProviders.length})',
                    style: AppText.medium(size: 13, color: context.appColors.textPlaceholder),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildProviderSearchField() {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.appColors.dividerSoft),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          Icon(Icons.search, size: 18, color: context.appColors.textPlaceholder),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _providerSearchCtrl,
              style: AppText.body(size: 14),
              decoration: InputDecoration(
                hintText: 'Search providers…',
                hintStyle: AppText.caption(color: context.appColors.textPlaceholder),
                border: InputBorder.none,
                isCollapsed: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          if (_providerSearchCtrl.text.isNotEmpty)
            IconButton(
              icon: Icon(Icons.close, size: 16, color: context.appColors.textPlaceholder),
              onPressed: () => setState(() => _providerSearchCtrl.clear()),
            ),
        ],
      ),
    );
  }

  Widget _providerTile(String slug, String name, String letter) {
    final selected = _slug == slug;
    final providerColor = AppColors.providerColor(slug);
    return InkWell(
      onTap: () => _selectProvider(slug),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    providerColor.withValues(alpha: 0.08),
                    providerColor.withValues(alpha: 0.02),
                  ],
                )
              : null,
          color: selected ? null : context.appColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? context.appColors.accent : context.appColors.dividerSoft,
            width: selected ? 2 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: providerColor.withValues(alpha: 0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  )
                ]
              : null,
        ),
        padding: const EdgeInsets.all(10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ProviderDot(slug: slug, letter: letter, size: 40, radius: 11),
            const SizedBox(height: 8),
            Text(
              name,
              maxLines: 1,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: AppText.medium(
                size: 12,
                color: selected ? context.appColors.accent : context.appColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // ── KEY SECTION ───────────────────────────────────────────────────────
  // ═══════════════════════════════════════════════════════════════════════

  Widget _buildKeySection(ProviderCatalog cat) {
    final showBaseUrl = _slug == 'custom';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        _buildProviderInfoCard(cat),
        if (showBaseUrl) ...[
          const SizedBox(height: 20),
          _sectionLabel('Base URL'),
          const SizedBox(height: 8),
          _buildBaseUrlField(cat),
        ],
        const SizedBox(height: 20),
        _sectionLabel('API Key'),
        const SizedBox(height: 8),
        // Shake wrapper
        TweenAnimationBuilder<double>(
          key: ValueKey(_shakeCount),
          tween: Tween(begin: _shakeCount > 0 ? 1.0 : 0.0, end: 0.0),
          duration: const Duration(milliseconds: 500),
          curve: Curves.elasticOut,
          builder: (context, value, child) => Transform.translate(
            offset: Offset(sin(value * pi * 3) * 8 * value, 0),
            child: child,
          ),
          child: _buildKeyField(cat),
        ),
        const SizedBox(height: 10),
        // Validation banner
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: _buildValidationBanner(),
        ),
        const SizedBox(height: 20),
        _sectionLabel('Label (optional)'),
        const SizedBox(height: 8),
        _buildLabelField(),
      ],
    );
  }

  Widget _buildBaseUrlField(ProviderCatalog cat) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.appColors.dividerSoft),
      ),
      child: TextField(
        controller: _baseUrlCtrl,
        style: AppText.mono(size: 15),
        decoration: const InputDecoration(
          hintText: 'https://api.openai.com/v1',
          border: InputBorder.none,
          isCollapsed: true,
          contentPadding: EdgeInsets.symmetric(vertical: 14),
        ),
        onChanged: (_) {
          setState(() {});
          _onKeyChanged(cat);
        },
      ),
    );
  }

  Widget _buildProviderInfoCard(ProviderCatalog cat) {
    final p = cat.bySlug(_slug!);
    if (p == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.appColors.infoBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          ProviderDot(slug: p.slug, letter: p.letter, size: 28, radius: 8),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _helperFor(_slug!),
              style: AppText.body(size: 13, color: context.appColors.infoText, h: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKeyField(ProviderCatalog cat) {
    return AnimatedBuilder(
      animation: _pulseCtrl,
      builder: (context, child) {
        Color borderColor;
        double borderWidth = 1;

        if (_validating) {
          borderColor = Color.lerp(
            context.appColors.dividerSoft,
            context.appColors.accent,
            _pulseCtrl.value,
          )!;
          borderWidth = 1.5;
        } else if (_keyValid == true) {
          borderColor = context.appColors.success;
          borderWidth = 1.5;
        } else if (_keyValid == false) {
          borderColor = context.appColors.danger;
          borderWidth = 1.5;
        } else {
          borderColor = context.appColors.dividerSoft;
        }

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: context.appColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: borderWidth),
          ),
          child: child,
        );
      },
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
          IconButton(
            icon: Icon(Icons.content_paste_rounded, size: 20, color: context.appColors.accent),
            tooltip: 'Paste from clipboard',
            onPressed: () async {
              final cd = await Clipboard.getData('text/plain');
              if (cd?.text != null) {
                _keyCtrl.text = cd!.text!.trim();
                setState(() {});
                _onKeyChanged(cat);
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildValidationBanner() {
    if (_keyValid == null || _validating) return const SizedBox.shrink();

    if (_keyValid == true) {
      final modelCount = _fetchedModels.length;
      return Padding(
        padding: const EdgeInsets.only(top: 2),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
          builder: (context, value, child) => Opacity(
            opacity: value,
            child: Transform.translate(
              offset: Offset(0, 8 * (1 - value)),
              child: child,
            ),
          ),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.appColors.successBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle_outline, size: 20, color: context.appColors.success),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    modelCount > 0
                        ? 'Key verified · $modelCount models available'
                        : 'Key verified',
                    style: AppText.medium(size: 13, color: context.appColors.success),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Error banner
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
        builder: (context, value, child) => Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 8 * (1 - value)),
            child: child,
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.appColors.dangerBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.appColors.dangerBorder),
          ),
          child: Row(
            children: [
              Icon(Icons.error_outline, size: 20, color: context.appColors.danger),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Invalid key — double-check and try again',
                  style: AppText.medium(size: 13, color: context.appColors.dangerText),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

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

  // ═══════════════════════════════════════════════════════════════════════
  // ── MODELS SECTION ────────────────────────────────────────────────────
  // ═══════════════════════════════════════════════════════════════════════

  Widget _buildModelsSection(ProviderCatalog cat) {
    final p = cat.bySlug(_slug!);
    final providerName = p?.displayName ?? _slug!;
    final filtered = _filteredModels;
    final filteredAllSelected = filtered.every((m) => m.selected);
    final selectedCount = _fetchedModels.where((m) => m.selected).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 28),
        Text(
          'Models from $providerName'.toUpperCase(),
          style: AppText.sectionLabel(color: context.appColors.textPlaceholder),
        ),
        const SizedBox(height: 12),
        _buildModelSearchBar(),
        const SizedBox(height: 12),
        // Compact select-all row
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
                      filteredAllSelected
                          ? Icons.check_box
                          : Icons.check_box_outline_blank,
                      key: ValueKey(filteredAllSelected),
                      size: 18,
                      color: filteredAllSelected
                          ? context.appColors.accent
                          : context.appColors.textPlaceholder,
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

  Widget _buildModelSearchBar() {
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
                hintText: 'Search models…',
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

  // ═══════════════════════════════════════════════════════════════════════
  // ── SAVE BUTTON ───────────────────────────────────────────────────────
  // ═══════════════════════════════════════════════════════════════════════

  Widget _buildSaveButton(ProviderCatalog cat) {
    final bool canSave = _keyCtrl.text.isNotEmpty && _slug != null && !_saving;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: GestureDetector(
        onTap: canSave ? () => _save(cat) : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 52,
          decoration: BoxDecoration(
            color: canSave
                ? context.appColors.accent
                : context.appColors.accent.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(26),
            boxShadow: canSave && _keyValid == true
                ? context.appColors.accentGlow
                : null,
          ),
          alignment: Alignment.center,
          child: _saving
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(
                            Colors.white.withValues(alpha: 0.8)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text('Saving…',
                        style: AppText.medium(size: 17, color: Colors.white)),
                  ],
                )
              : Text('Save',
                  style: AppText.medium(size: 17, color: Colors.white)),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════
// ── MODEL CHECK ROW ─────────────────────────────────────────────────────
// ═════════════════════════════════════════════════════════════════════════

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
                  Text(model.id,
                      style: AppText.mono(size: 11)
                          .copyWith(color: context.appColors.textPlaceholder)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
