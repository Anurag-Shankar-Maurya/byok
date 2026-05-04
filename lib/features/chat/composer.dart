import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../core/tokens.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import 'model_picker_sheet.dart';
import 'attach_sheet.dart';

class Composer extends ConsumerWidget {
  final TextEditingController controller;
  final Future<void> Function(String text) onSend;
  final bool showFormattingBar;
  const Composer({
    super.key,
    required this.controller,
    required this.onSend,
    this.showFormattingBar = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider).asData?.value;

    AiModel? getDefaultModel() {
      if (settings == null || settings.models.isEmpty) return null;

      if (settings.defaultModelId.isNotEmpty) {
        final found = settings.models.firstWhere(
          (m) => m.id == settings.defaultModelId,
          orElse: () => settings.models.first,
        );
        return found;
      }
      return settings.models.first;
    }

    final defaultModel = getDefaultModel();
    final hasModel = defaultModel != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(color: context.appColors.bg),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showFormattingBar)
                _FormattingBar(controller: controller),
              CardBoxComposer(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                  child: Column(
                    children: [
                      TextField(
                        controller: controller,
                        minLines: 1,
                        maxLines: 5,
                        style: AppText.body(size: 16),
                        decoration: InputDecoration(
                          hintText: 'Type a message',
                          hintStyle: AppText.body(size: 16, color: context.appColors.textPlaceholder),
                          border: InputBorder.none,
                          isCollapsed: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                        onChanged: (_) => (context as Element).markNeedsBuild(),
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: Icon(Symbols.attach_file, size: 22, color: context.appColors.textPrimary),
                            onPressed: () => showAttachSheet(context),
                          ),
                          InkWell(
                            onTap: () => showModelPickerSheet(context),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: context.appColors.surfaceTint,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 120,
                                    child: Text(
                                      defaultModel?.name ?? 'No model selected',
                                      style: AppText.medium(size: 13, color: context.appColors.textMuted),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(Symbols.expand_more, size: 18, color: context.appColors.textMuted),
                                ],
                              ),
                            ),
                          ),
                          const Spacer(),
                          _SendButton(
                            enabled: controller.text.trim().isNotEmpty && hasModel,
                            onTap: () async {
                              final t = controller.text.trim();
                              if (t.isEmpty || !hasModel) return;
                              controller.clear();
                              FocusScope.of(context).unfocus();
                              await onSend(t);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CardBoxComposer extends StatelessWidget {
  final Widget child;
  const CardBoxComposer({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppShadows.elevated,
      ),
      child: child,
    );
  }
}

class _FormattingBar extends StatelessWidget {
  final TextEditingController controller;
  const _FormattingBar({required this.controller});

  void _insertMarkdown(String before, [String after = '']) {
    final text = controller.text;
    final selection = controller.selection;

    if (selection.start < 0) {
      return;
    }

    final selectedText = text.substring(selection.start, selection.end);

    final newText = text.replaceRange(
      selection.start,
      selection.end,
      '$before$selectedText${after.isEmpty ? before : after}',
    );

    controller.value = controller.value.copyWith(
      text: newText,
      selection: TextSelection.collapsed(
        offset: selection.start + before.length + selectedText.length,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            _FormatButton(
              icon: Symbols.format_bold,
              tooltip: 'Bold',
              onPressed: () => _insertMarkdown('**'),
            ),
            _FormatButton(
              icon: Symbols.format_italic,
              tooltip: 'Italic',
              onPressed: () => _insertMarkdown('_'),
            ),
            _FormatButton(
              icon: Symbols.strikethrough_s,
              tooltip: 'Strikethrough',
              onPressed: () => _insertMarkdown('~~'),
            ),
            const SizedBox(width: 8),
            _FormatButton(
              icon: Symbols.code,
              tooltip: 'Inline Code',
              onPressed: () => _insertMarkdown('`'),
            ),
            _FormatButton(
              icon: Symbols.dataset,
              tooltip: 'Code Block',
              onPressed: () => _insertMarkdown('```\n', '\n```'),
            ),
            const SizedBox(width: 8),
            _FormatButton(
              icon: Symbols.title,
              tooltip: 'Heading',
              onPressed: () => _insertMarkdown('# '),
            ),
            _FormatButton(
              icon: Symbols.format_list_bulleted,
              tooltip: 'Bullet List',
              onPressed: () => _insertMarkdown('• '),
            ),
            _FormatButton(
              icon: Symbols.format_list_numbered,
              tooltip: 'Numbered List',
              onPressed: () => _insertMarkdown('1. '),
            ),
            const SizedBox(width: 8),
            _FormatButton(
              icon: Symbols.format_quote,
              tooltip: 'Quote',
              onPressed: () => _insertMarkdown('> '),
            ),
            _FormatButton(
              icon: Symbols.link,
              tooltip: 'Link',
              onPressed: () => _insertMarkdown('[', '](url)'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormatButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const _FormatButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(8),
          child: Icon(
            icon,
            size: 20,
            color: context.appColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  final bool enabled;
  final VoidCallback onTap;
  const _SendButton({required this.enabled, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: enabled ? context.appColors.accent : context.appColors.divider,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: const Icon(Symbols.arrow_upward, size: 20, color: Colors.white),
      ),
    );
  }
}
