import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../state/providers.dart';
import '../../data/settings_repository.dart';

void showSystemPromptPickerSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => const SystemPromptPickerSheet(),
  );
}

class SystemPromptPickerSheet extends ConsumerStatefulWidget {
  const SystemPromptPickerSheet({super.key});

  @override
  ConsumerState<SystemPromptPickerSheet> createState() => _SystemPromptPickerSheetState();
}

class _SystemPromptPickerSheetState extends ConsumerState<SystemPromptPickerSheet> {
  late final TextEditingController _ctrl;
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    final systemPrompt = ref.read(settingsProvider).asData?.value.systemPrompt ?? '';
    _ctrl = TextEditingController(text: systemPrompt);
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
    await ref.read(settingsProvider.notifier).save(s.copyWith(
          systemPrompt: _ctrl.text,
        ));
    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('System prompt applied'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: context.appColors.accent,
        ),
      );
    }
  }

  Future<void> _saveAsTemplate() async {
    final prompt = _ctrl.text.trim();
    if (prompt.isEmpty) return;

    final title = await showDialog<String>(
      context: context,
      builder: (context) {
        final c = TextEditingController();
        return AlertDialog(
          backgroundColor: context.appColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Row(
            children: [
              Icon(Icons.save_as_outlined, color: context.appColors.accent),
              const SizedBox(width: 8),
              Text('Save as Template', style: AppText.medium(size: 18)),
            ],
          ),
          content: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: context.appColors.bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.appColors.dividerSoft),
            ),
            child: TextField(
              controller: c,
              autofocus: true,
              style: AppText.body(size: 15),
              decoration: const InputDecoration(
                hintText: 'Template Name (e.g. My Engineer)',
                border: InputBorder.none,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel', style: AppText.medium(size: 14, color: context.appColors.textMuted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: context.appColors.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              onPressed: () => Navigator.pop(context, c.text.trim()),
              child: Text('Save', style: AppText.medium(size: 14)),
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Template saved'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _showEditDialog(CustomPrompt existingPrompt) async {
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (ctx) => _AddEditTemplateDialog(existingPrompt: existingPrompt),
    );

    if (result != null) {
      final s = ref.read(settingsProvider).asData?.value;
      if (s == null) return;

      final updatedPrompts = List<CustomPrompt>.from(s.customPrompts);
      final idx = updatedPrompts.indexWhere((x) => x.id == existingPrompt.id);
      if (idx != -1) {
        updatedPrompts[idx] = CustomPrompt(
          id: existingPrompt.id,
          title: result.$1,
          prompt: result.$2,
        );
        await ref.read(settingsProvider.notifier).save(s.copyWith(customPrompts: updatedPrompts));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Template updated'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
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
    final isEnabled = settings?.systemPromptEnabled ?? false;
    final lines = _ctrl.text.split('\n').length;
    final chars = _ctrl.text.length;

    final customPrompts = settings?.customPrompts ?? [];
    final showSearch = customPrompts.length > 5;

    final filteredCustom = customPrompts
        .where((p) =>
            p.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            p.prompt.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      expand: false,
      builder: (_, scrollController) => Container(
        decoration: BoxDecoration(
          color: context.appColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            const BottomSheetHandle(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Row(
                children: [
                  Text('System Instruction', style: AppText.medium(size: 20)),
                  const Spacer(),
                  IconButton(
                    icon: Icon(Icons.settings_outlined, size: 22, color: context.appColors.textMuted),
                    onPressed: () {
                      Navigator.of(context).pop();
                      context.push('/settings/system-prompt');
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                children: [
                  Text('Sent at the start of every chat. Use it to set tone, persona, or constraints.',
                      style: AppText.body(size: 13, color: context.appColors.textMuted, h: 1.5)),
                  const SizedBox(height: 14),
                  // Global Switch Card
                  CardBox(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    child: Row(
                      children: [
                        Icon(
                          Icons.psychology_outlined,
                          color: isEnabled ? context.appColors.accent : context.appColors.textPlaceholder,
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Enable system prompt', style: AppText.medium(size: 15)),
                              Text(
                                'Applies to the start of all chat sessions',
                                style: AppText.caption(color: context.appColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: isEnabled,
                          onChanged: (val) async {
                            final s = ref.read(settingsProvider).asData?.value;
                            if (s != null) {
                              await ref.read(settingsProvider.notifier).save(s.copyWith(systemPromptEnabled: val));
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Opacity(
                    opacity: isEnabled ? 1.0 : 0.65,
                    child: CardBox(
                      padding: const EdgeInsets.all(16),
                      child: TextField(
                        controller: _ctrl,
                        maxLines: 8,
                        enabled: isEnabled,
                        style: AppText.mono(size: 13),
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: isEnabled
                              ? 'Type custom system instructions...'
                              : 'System instructions are currently disabled.',
                          hintStyle: AppText.body(size: 13, color: context.appColors.textPlaceholder),
                          border: InputBorder.none,
                          isCollapsed: true,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    child: Opacity(
                      opacity: isEnabled ? 1.0 : 0.65,
                      child: Row(
                        children: [
                          Text('Plain text · $lines lines', style: AppText.caption()),
                          const Spacer(),
                          TextButton(
                            onPressed: (!isEnabled || _ctrl.text.trim().isEmpty) ? null : _saveAsTemplate,
                            child: Text('Save as template', style: AppText.medium(size: 12, color: context.appColors.accent)),
                          ),
                          const SizedBox(width: 8),
                          Text('$chars / 4000', style: AppText.caption()),
                        ],
                      ),
                    ),
                  ),
                  if (showSearch) ...[
                    const SizedBox(height: 8),
                    Container(
                      height: 48,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: context.appColors.bg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: context.appColors.dividerSoft),
                      ),
                      child: Row(
                        children: [
                          const SizedBox(width: 14),
                          Icon(Icons.search, size: 18, color: context.appColors.textPlaceholder),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _searchCtrl,
                              style: AppText.body(size: 14),
                              decoration: InputDecoration(
                                hintText: 'Search templates...',
                                hintStyle: AppText.caption(color: context.appColors.textPlaceholder),
                                border: InputBorder.none,
                                isCollapsed: true,
                                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              onChanged: (v) => setState(() => _searchQuery = v),
                            ),
                          ),
                          if (_searchCtrl.text.isNotEmpty)
                            IconButton(
                              icon: Icon(Icons.close, size: 16, color: context.appColors.textPlaceholder),
                              onPressed: () => setState(() {
                                _searchCtrl.clear();
                                _searchQuery = '';
                              }),
                            ),
                        ],
                      ),
                    ),
                  ],
                  if (filteredCustom.isNotEmpty) ...[
                    const SectionLabel('Templates'),
                    for (final p in filteredCustom) _buildPromptCard(p),
                  ],
                  if (showSearch && filteredCustom.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Center(
                        child: Text(
                          'No templates matching "$_searchQuery"',
                          style: AppText.caption(),
                        ),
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
    );
  }

  Widget _buildPromptCard(CustomPrompt p) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: CardBox(
        padding: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            final settings = ref.read(settingsProvider).asData?.value;
            final isEnabled = settings?.systemPromptEnabled ?? false;
            if (isEnabled) {
              _ctrl.text = p.prompt;
              setState(() {});
            }
          },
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
                      onPressed: () => _showEditDialog(p),
                      visualDensity: VisualDensity.compact,
                    ),
                    IconButton(
                      icon: Icon(Icons.delete_outline_rounded, size: 18, color: context.appColors.danger),
                      onPressed: () => _deleteTemplate(p),
                      visualDensity: VisualDensity.compact,
                    ),
                    const SizedBox(width: 4),
                    TextButton(
                      onPressed: () {
                        final settings = ref.read(settingsProvider).asData?.value;
                        final isEnabled = settings?.systemPromptEnabled ?? false;
                        if (isEnabled) {
                          _ctrl.text = p.prompt;
                          setState(() {});
                        }
                      },
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text('Use', style: AppText.medium(size: 13, color: context.appColors.accent)),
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
