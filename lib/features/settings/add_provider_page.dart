import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/adapters.dart';
import '../../data/provider_catalog.dart';
import '../../state/providers.dart';

class AddProviderPage extends ConsumerStatefulWidget {
  final String? initialSlug;
  const AddProviderPage({super.key, this.initialSlug});
  @override
  ConsumerState<AddProviderPage> createState() => _AddProviderPageState();
}

class _AddProviderPageState extends ConsumerState<AddProviderPage> {
  String? _slug;
  final _keyCtrl = TextEditingController();
  final _labelCtrl = TextEditingController();
  bool _testing = false;
  String? _testResult;

  @override
  void initState() {
    super.initState();
    _slug = widget.initialSlug ?? 'openai';
  }

  @override
  void dispose() {
    _keyCtrl.dispose();
    _labelCtrl.dispose();
    super.dispose();
  }

  Future<void> _test(ProviderCatalog cat) async {
    final p = cat.bySlug(_slug!);
    if (p == null || _keyCtrl.text.isEmpty) return;
    setState(() {
      _testing = true;
      _testResult = null;
    });
    final ok = await AdapterFactory.forProvider(p).testKey(_keyCtrl.text.trim(), p.baseUrl);
    if (!mounted) return;
    setState(() {
      _testing = false;
      _testResult = ok ? 'Key works' : 'Key failed';
    });
  }

  Future<void> _save(ProviderCatalog cat) async {
    if (_slug == null || _keyCtrl.text.isEmpty) return;
    final status = _testResult == 'Key works' ? KeyStatus.active : KeyStatus.idle;
    await ref.read(keysProvider.notifier).save(ApiKey(
          providerSlug: _slug!,
          key: _keyCtrl.text.trim(),
          label: _labelCtrl.text.trim().isEmpty ? null : _labelCtrl.text.trim(),
          status: status,
        ));
    if (!mounted) return;
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(providerCatalogProvider).asData?.value;
    return Scaffold(
      backgroundColor: context.appColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            const ScreenHeader(title: 'Add a provider'),
            Expanded(
              child: catalog == null
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                      children: [
                        _label('Provider'),
                        const SizedBox(height: 12),
                        _providerGrid(catalog),
                        const SizedBox(height: 24),
                        _label('API Key'),
                        const SizedBox(height: 8),
                        _keyField(),
                        const SizedBox(height: 8),
                        Text(_helperFor(_slug!), style: AppText.caption().copyWith(height: 1.4)),
                        const SizedBox(height: 24),
                        _label('Label (optional)'),
                        const SizedBox(height: 8),
                        _labelField(),
                        if (_testResult != null) ...[
                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _testResult == 'Key works' ? context.appColors.successBg : context.appColors.dangerBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(_testResult!,
                                style: AppText.medium(
                                    size: 14,
                                    color: _testResult == 'Key works' ? context.appColors.success : context.appColors.danger)),
                          ),
                        ],
                      ],
                    ),
            ),
            if (catalog != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: SecondaryPillButton(
                        label: _testing ? 'Testing…' : 'Test',
                        onTap: _testing ? null : () => _test(catalog),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: PrimaryPillButton(
                        label: 'Save key',
                        height: 52,
                        onTap: () => _save(catalog),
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

  String _helperFor(String slug) => switch (slug) {
        'openai' => 'Find this in platform.openai.com → API Keys.',
        'anthropic' => 'Find this in console.anthropic.com → Settings → API Keys.',
        'google-gemini' => 'Find this in aistudio.google.com → Get API key.',
        'qwen' => 'Find this in dashscope.console.aliyun.com.',
        _ => 'Paste the key from the provider console.',
      };

  Widget _label(String s) => Text(s.toUpperCase(),
      style: AppText.medium(size: 13, color: context.appColors.textPlaceholder).copyWith(letterSpacing: 0.78));

  Widget _providerGrid(ProviderCatalog cat) {
    final featured = cat.featured;
    return Column(
      children: [
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 4,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1,
          children: [
            for (final p in featured) _providerTile(p.slug, p.displayName, p.letter),
          ],
        ),
        const SizedBox(height: 12),
        SecondaryPillButton(
          label: 'More providers (${cat.all.length})',
          icon: Symbols.expand_more,
          height: 44,
          onTap: () async {
            final picked = await showModalBottomSheet<String>(
              context: context,
              isScrollControlled: true,
              builder: (_) => _AllProvidersSheet(catalog: cat),
            );
            if (picked != null) setState(() => _slug = picked);
          },
        ),
      ],
    );
  }

  Widget _providerTile(String slug, String name, String letter) {
    final selected = _slug == slug;
    return InkWell(
      onTap: () => setState(() => _slug = slug),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: context.appColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? context.appColors.accent : context.appColors.dividerSoft,
            width: selected ? 2 : 1,
          ),
          boxShadow: selected ? AppShadows.accentGlow : null,
        ),
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ProviderDot(slug: slug, letter: letter, size: 32, radius: 9),
            const SizedBox(height: 6),
            Text(name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(size: 11)),
          ],
        ),
      ),
    );
  }

  Widget _keyField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.appColors.dividerSoft),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _keyCtrl,
              style: AppText.mono(size: 14),
              decoration: const InputDecoration(
                hintText: 'sk-…',
                border: InputBorder.none,
                isCollapsed: true,
                contentPadding: EdgeInsets.symmetric(vertical: 14),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          TextButton(
            onPressed: () async {
              final cd = await Clipboard.getData('text/plain');
              if (cd?.text != null) {
                _keyCtrl.text = cd!.text!.trim();
                setState(() {});
              }
            },
            child: Text('Paste', style: AppText.medium(size: 13, color: context.appColors.accent)),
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
        .where((p) => p.displayName.toLowerCase().contains(_q.text.toLowerCase()))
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
                  prefixIcon: Icon(Symbols.search, color: context.appColors.textPlaceholder),
                  filled: true,
                  fillColor: context.appColors.bg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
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
