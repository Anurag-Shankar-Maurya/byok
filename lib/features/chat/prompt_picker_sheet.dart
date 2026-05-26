import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../state/providers.dart';
import '../../data/settings_repository.dart';

void showPromptPickerSheet(BuildContext context, {required ValueChanged<String> onPromptPicked}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => PromptPickerSheet(onPromptPicked: onPromptPicked),
  );
}

class PromptPickerSheet extends ConsumerStatefulWidget {
  final ValueChanged<String> onPromptPicked;
  const PromptPickerSheet({super.key, required this.onPromptPicked});

  @override
  ConsumerState<PromptPickerSheet> createState() => _PromptPickerSheetState();
}

class _PromptPickerSheetState extends ConsumerState<PromptPickerSheet> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).asData?.value;
    final prompts = settings?.customPrompts ?? [];
    final searchQuery = _searchCtrl.text.toLowerCase().trim();

    final filteredPrompts = prompts.where((p) {
      return p.title.toLowerCase().contains(searchQuery) ||
          p.prompt.toLowerCase().contains(searchQuery);
    }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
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
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Row(
                children: [
                  Text('Prompt Templates', style: AppText.medium(size: 20)),
                  const Spacer(),
                  IconButton(
                    icon: Icon(Icons.settings_outlined, size: 22, color: context.appColors.textMuted),
                    onPressed: () {
                      Navigator.of(context).pop();
                      context.push('/settings/templates');
                    },
                  ),
                ],
              ),
            ),
            if (prompts.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: context.appColors.bg,
                    borderRadius: BorderRadius.circular(14),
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
                            hintText: 'Search prompts...',
                            hintStyle: AppText.caption(color: context.appColors.textPlaceholder),
                            border: InputBorder.none,
                            isCollapsed: true,
                            contentPadding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onChanged: (_) => setState(() {}),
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
              child: prompts.isEmpty
                  ? _buildEmptyState()
                  : filteredPrompts.isEmpty
                      ? _buildNoResultsState()
                      : ListView.builder(
                          controller: scrollController,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                          itemCount: filteredPrompts.length,
                          itemBuilder: (ctx, i) {
                            final p = filteredPrompts[i];
                            return _buildPromptCard(p);
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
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
            child: Icon(Icons.edit_note, size: 36, color: context.appColors.accent),
          ),
          const SizedBox(height: 20),
          Text('No templates saved', style: AppText.medium(size: 18)),
          const SizedBox(height: 8),
          Text(
            'Import default templates or save custom canned messages in settings to reply instantly.',
            textAlign: TextAlign.center,
            style: AppText.body(size: 14, color: context.appColors.textMuted).copyWith(height: 1.5),
          ),
          const SizedBox(height: 24),
          PrimaryPillButton(
            label: 'Manage Templates',
            height: 48,
            onTap: () {
              Navigator.pop(context);
              context.push('/settings/templates');
            },
          ),
        ],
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
          onTap: () {
            widget.onPromptPicked(p.prompt);
            Navigator.pop(context);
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
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: context.appColors.textPlaceholder,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  p.prompt.length > 120 ? '${p.prompt.substring(0, 120)}…' : p.prompt,
                  style: AppText.body(size: 13, color: context.appColors.textMuted).copyWith(height: 1.45),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
