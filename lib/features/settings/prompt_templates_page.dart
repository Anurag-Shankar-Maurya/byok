import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../state/providers.dart';
import '../../data/settings_repository.dart';

class PromptTemplatesPage extends ConsumerStatefulWidget {
  const PromptTemplatesPage({super.key});

  @override
  ConsumerState<PromptTemplatesPage> createState() => _PromptTemplatesPageState();
}

class _PromptTemplatesPageState extends ConsumerState<PromptTemplatesPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _importDefaultTemplates() async {
    try {
      final jsonStr = await DefaultAssetBundle.of(context).loadString('assets/default_templates.json');
      final List<dynamic> data = jsonDecode(jsonStr);

      final s = ref.read(settingsProvider).asData?.value;
      if (s == null) return;

      final List<CustomPrompt> imported = [];
      int baseTime = DateTime.now().millisecondsSinceEpoch;
      for (int i = 0; i < data.length; i++) {
        final item = data[i];
        imported.add(CustomPrompt(
          id: (baseTime + i).toString(),
          title: item['title'] ?? '',
          prompt: item['prompt'] ?? '',
        ));
      }

      await ref.read(settingsProvider.notifier).save(s.copyWith(
            customPrompts: [...s.customPrompts, ...imported],
          ));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Imported ${imported.length} default templates successfully'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to import templates: $e'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: context.appColors.danger,
          ),
        );
      }
    }
  }

  Future<void> _showAddEditDialog({CustomPrompt? existingPrompt}) async {
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (ctx) => _AddEditTemplateDialog(existingPrompt: existingPrompt),
    );

    if (result != null) {
      final s = ref.read(settingsProvider).asData?.value;
      if (s == null) return;

      final updatedPrompts = List<CustomPrompt>.from(s.customPrompts);
      final isEdit = existingPrompt != null && existingPrompt.id.isNotEmpty;
      if (isEdit) {
        final idx = updatedPrompts.indexWhere((x) => x.id == existingPrompt.id);
        if (idx != -1) {
          updatedPrompts[idx] = CustomPrompt(
            id: existingPrompt.id,
            title: result.$1,
            prompt: result.$2,
          );
        }
      } else {
        updatedPrompts.add(CustomPrompt(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          title: result.$1,
          prompt: result.$2,
        ));
      }

      await ref.read(settingsProvider.notifier).save(s.copyWith(customPrompts: updatedPrompts));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEdit ? 'Template updated' : 'Template added'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _deleteTemplate(CustomPrompt p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.appColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text('Delete Template?', style: AppText.medium(size: 18)),
        content: Text(
          'Are you sure you want to permanently remove "${p.title}"?',
          style: AppText.body(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: AppText.medium(size: 14, color: ctx.appColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: ctx.appColors.danger,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete', style: AppText.medium(size: 14)),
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

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Template deleted'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).asData?.value;
    final customPrompts = settings?.customPrompts ?? [];
    final showSearch = customPrompts.length > 5;

    final filteredCustom = customPrompts
        .where((p) =>
            p.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            p.prompt.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();

    return Scaffold(
      backgroundColor: context.appColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              children: [
                const ScreenHeader(title: 'Prompt Templates'),
                Expanded(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        child: Text(
                          'Save canned messages, questions, and task definitions to insert instantly when chatting.',
                          style: AppText.body(size: 13, color: context.appColors.textMuted).copyWith(height: 1.45),
                        ),
                      ),
                      if (showSearch)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          child: CardBox(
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
                        ),
                      Expanded(
                        child: customPrompts.isEmpty
                            ? _buildEmptyState()
                            : filteredCustom.isEmpty
                                ? _buildNoResultsState()
                                : ListView.builder(
                                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
                                    itemCount: filteredCustom.length,
                                    itemBuilder: (ctx, i) {
                                      final p = filteredCustom[i];
                                      return _buildPromptCard(p);
                                    },
                                  ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: PrimaryPillButton(
                    label: 'Add New Template',
                    onTap: () => _showAddEditDialog(),
                    height: 52,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: context.appColors.infoBg,
                borderRadius: BorderRadius.circular(16),
              ),
              alignment: Alignment.center,
              child: Icon(Icons.note_alt_outlined, size: 36, color: context.appColors.accent),
            ),
            const SizedBox(height: 20),
            Text('No templates saved', style: AppText.medium(size: 18)),
            const SizedBox(height: 8),
            Text(
              'Add templates here, and they will immediately become selectable in the Chat page and Attach Sheet.',
              textAlign: TextAlign.center,
              style: AppText.body(size: 14, color: context.appColors.textMuted).copyWith(height: 1.5),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: PrimaryPillButton(
                    label: 'Import Default Templates',
                    height: 48,
                    onTap: _importDefaultTemplates,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoResultsState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          'No templates match your search.',
          style: AppText.body(size: 14, color: context.appColors.textMuted),
        ),
      ),
    );
  }

  Widget _buildPromptCard(CustomPrompt p) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: CardBox(
        padding: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showAddEditDialog(existingPrompt: p),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(p.title, style: AppText.medium(size: 15)),
                    ),
                    IconButton(
                      icon: Icon(Icons.edit_outlined, size: 18, color: context.appColors.textMuted),
                      onPressed: () => _showAddEditDialog(existingPrompt: p),
                      visualDensity: VisualDensity.compact,
                    ),
                    IconButton(
                      icon: Icon(Icons.delete_outline_rounded, size: 18, color: context.appColors.danger),
                      onPressed: () => _deleteTemplate(p),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.appColors.bg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    p.prompt,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.mono(size: 12).copyWith(height: 1.45),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddEditTemplateDialog extends StatefulWidget {
  final CustomPrompt? existingPrompt;
  const _AddEditTemplateDialog({this.existingPrompt});

  @override
  State<_AddEditTemplateDialog> createState() => _AddEditTemplateDialogState();
}

class _AddEditTemplateDialogState extends State<_AddEditTemplateDialog> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _promptCtrl;
  late final bool _isEdit;

  @override
  void initState() {
    super.initState();
    _isEdit = widget.existingPrompt != null && widget.existingPrompt!.id.isNotEmpty;
    _titleCtrl = TextEditingController(text: widget.existingPrompt?.title ?? '');
    _promptCtrl = TextEditingController(text: widget.existingPrompt?.prompt ?? '');
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _promptCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: context.appColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Row(
        children: [
          Icon(
            _isEdit ? Icons.edit_note_outlined : Icons.add_comment_outlined,
            color: context.appColors.accent,
          ),
          const SizedBox(width: 8),
          Text(
            _isEdit ? 'Edit Template' : 'New Template',
            style: AppText.medium(size: 18),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Create reusable templates to insert instantly in your chats or system prompt.',
              style: AppText.body(size: 13, color: context.appColors.textMuted).copyWith(height: 1.4),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: context.appColors.bg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.appColors.dividerSoft),
              ),
              child: TextField(
                controller: _titleCtrl,
                autofocus: !_isEdit,
                style: AppText.body(size: 15),
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: 'Name (e.g., Code Explainer)',
                  hintStyle: AppText.caption(color: context.appColors.textPlaceholder),
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: context.appColors.bg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.appColors.dividerSoft),
              ),
              child: TextField(
                controller: _promptCtrl,
                style: AppText.mono(size: 13),
                minLines: 3,
                maxLines: 10,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Template content...',
                  hintStyle: AppText.caption(color: context.appColors.textPlaceholder),
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Use {{variable_name}} for dynamic placeholders.',
                style: AppText.body(size: 12, color: context.appColors.textMuted),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Cancel',
            style: AppText.medium(size: 14, color: context.appColors.textMuted),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: context.appColors.accent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 0,
          ),
          onPressed: () {
            final t = _titleCtrl.text.trim();
            final p = _promptCtrl.text.trim();
            if (t.isNotEmpty && p.isNotEmpty) {
              Navigator.pop(context, (t, p));
            }
          },
          child: Text(_isEdit ? 'Save' : 'Add', style: AppText.medium(size: 14)),
        ),
      ],
    );
  }
}
