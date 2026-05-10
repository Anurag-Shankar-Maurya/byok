import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../state/providers.dart';
import '../../data/settings_repository.dart';

class SystemPromptPage extends ConsumerStatefulWidget {
  const SystemPromptPage({super.key});
  @override
  ConsumerState<SystemPromptPage> createState() => _SystemPromptPageState();
}

class _SystemPromptPageState extends ConsumerState<SystemPromptPage> {
  late final TextEditingController _ctrl;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  static const _templates = [
    ('Engineer', 'Concise, code-first', 'You are a concise senior engineer. Default to runnable code.'),
    ('Tutor', 'Explain step by step', 'You are a patient tutor. Explain concepts in small steps with examples.'),
    ('Editor', 'Improve writing in place', 'You are an editor. Improve clarity and concision while keeping the author voice.'),
    ('Translator', 'Render in target language', 'You are a translator. Output only the translation. Preserve formatting.'),
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: ref.read(settingsProvider).asData?.value.systemPrompt ?? '');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = ref.read(settingsProvider).asData?.value;
    if (s == null) return;
    await ref.read(settingsProvider.notifier).save(s.copyWith(systemPrompt: _ctrl.text));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('System prompt saved')));
  }

  Future<void> _saveAsTemplate() async {
    final prompt = _ctrl.text.trim();
    if (prompt.isEmpty) return;

    final title = await showDialog<String>(
      context: context,
      builder: (context) {
        final c = TextEditingController();
        return AlertDialog(
          backgroundColor: context.appColors.bg,
          title: Text('Save as Template', style: AppText.medium(size: 18)),
          content: TextField(
            controller: c,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Template Name (e.g. My Engineer)'),
            style: AppText.body(),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            TextButton(
              onPressed: () => Navigator.pop(context, c.text.trim()),
              child: Text('Save', style: TextStyle(color: context.appColors.accent)),
            ),
          ],
        );
      },
    );

    if (title != null && title.isNotEmpty) {
      final s = ref.read(settingsProvider).asData?.value;
      if (s == null) return;
      final newPrompt = CustomPrompt(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        prompt: prompt,
      );
      await ref.read(settingsProvider.notifier).save(s.copyWith(
            customPrompts: [...s.customPrompts, newPrompt],
          ));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Template saved')));
    }
  }

  Future<void> _deleteTemplate(CustomPrompt p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.appColors.bg,
        title: Text('Delete Template?', style: AppText.medium(size: 18)),
        content: Text('Are you sure you want to remove "${p.title}"?', style: AppText.body()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (ok == true) {
      final s = ref.read(settingsProvider).asData?.value;
      if (s == null) return;
      await ref.read(settingsProvider.notifier).save(s.copyWith(
            customPrompts: s.customPrompts.where((x) => x.id != p.id).toList(),
          ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).asData?.value;
    final lines = _ctrl.text.split('\n').length;
    final chars = _ctrl.text.length;

    final customPrompts = settings?.customPrompts ?? [];
    final totalTemplates = customPrompts.length + _templates.length;
    final showSearch = totalTemplates > 10;

    final filteredCustom = customPrompts
        .where((p) =>
            p.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            p.prompt.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();

    final filteredDefault = _templates
        .where((t) =>
            t.$1.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            t.$2.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            t.$3.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();

    return Scaffold(
      backgroundColor: context.appColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              children: [
                const ScreenHeader(title: 'System prompt'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                    children: [
                      Text('Sent at the start of every chat. Use it to set tone, persona, or constraints.',
                          style: AppText.body(size: 13, color: context.appColors.textMuted, h: 1.5)),
                      const SizedBox(height: 14),
                      CardBox(
                        padding: const EdgeInsets.all(16),
                        child: TextField(
                          controller: _ctrl,
                          maxLines: 8,
                          style: AppText.mono(size: 13),
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(border: InputBorder.none, isCollapsed: true),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                        child: Row(
                          children: [
                            Text('Plain text · $lines lines', style: AppText.caption()),
                            const Spacer(),
                            TextButton(
                              onPressed: _ctrl.text.trim().isEmpty ? null : _saveAsTemplate,
                              child: Text('Save as template', style: AppText.medium(size: 12, color: context.appColors.accent)),
                            ),
                            const SizedBox(width: 8),
                            Text('$chars / 4000', style: AppText.caption()),
                          ],
                        ),
                      ),
                      if (showSearch) ...[
                        const SizedBox(height: 8),
                        CardBox(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: TextField(
                            controller: _searchCtrl,
                            style: AppText.body(size: 14),
                            onChanged: (v) => setState(() => _searchQuery = v),
                            decoration: InputDecoration(
                              hintText: 'Search templates...',
                              hintStyle: AppText.body(size: 14, color: context.appColors.textPlaceholder),
                              border: InputBorder.none,
                              icon: Icon(Icons.search, size: 18, color: context.appColors.textMuted),
                              suffixIcon: _searchQuery.isEmpty
                                  ? null
                                  : IconButton(
                                      onPressed: () {
                                        _searchCtrl.clear();
                                        setState(() => _searchQuery = '');
                                      },
                                      icon: const Icon(Icons.close, size: 16),
                                    ),
                            ),
                          ),
                        ),
                      ],
                      if (filteredCustom.isNotEmpty) ...[
                        const SectionLabel('Your Templates'),
                        for (final p in filteredCustom) ...[
                          CardBox(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(p.title, style: AppText.medium(size: 14)),
                                      const SizedBox(height: 1),
                                      Text(
                                        p.prompt.replaceAll('\n', ' '),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppText.caption(),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => _deleteTemplate(p),
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                  visualDensity: VisualDensity.compact,
                                  color: context.appColors.textMuted,
                                ),
                                TextButton(
                                  onPressed: () {
                                    _ctrl.text = p.prompt;
                                    setState(() {});
                                  },
                                  child: Text('Use', style: AppText.medium(size: 13, color: context.appColors.accent)),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                      if (filteredDefault.isNotEmpty) ...[
                        const SectionLabel('Default Templates'),
                        for (final t in filteredDefault) ...[
                          CardBox(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(t.$1, style: AppText.medium(size: 14)),
                                      const SizedBox(height: 1),
                                      Text(t.$2, style: AppText.caption()),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    _ctrl.text = t.$3;
                                    setState(() {});
                                  },
                                  child: Text('Use', style: AppText.medium(size: 13, color: context.appColors.accent)),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                      if (showSearch && filteredCustom.isEmpty && filteredDefault.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(32),
                          child: Center(
                            child: Text('No templates matching "$_searchQuery"',
                                style: AppText.caption()),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: PrimaryPillButton(label: 'Save and Use', onTap: _save, height: 52),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
