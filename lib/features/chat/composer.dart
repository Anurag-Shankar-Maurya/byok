import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import 'model_picker_sheet.dart';
import 'attach_sheet.dart';

class Composer extends ConsumerStatefulWidget {
  final TextEditingController controller;
  final Future<void> Function(String text, List<MessagePart> attachments) onSend;
  final String? modelId;
  final ValueChanged<AiModel>? onModelSelected;
  final bool isStreaming;
  final VoidCallback? onStop;
  
  const Composer({
    super.key,
    required this.controller,
    required this.onSend,
    this.modelId,
    this.onModelSelected,
    this.isStreaming = false,
    this.onStop,
  });

  @override
  ConsumerState<Composer> createState() => _ComposerState();
}

class _ComposerState extends ConsumerState<Composer> {
  final List<MessagePart> _activeAttachments = [];

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  void _addAttachment(MessagePart part) {
    setState(() {
      _activeAttachments.add(part);
    });
  }

  void _removeAttachment(int index) {
    setState(() {
      _activeAttachments.removeAt(index);
    });
  }

  void _appendPrompt(String text) {
    final currentText = widget.controller.text;
    final selection = widget.controller.selection;
    
    if (selection.isValid && selection.start >= 0) {
      final newText = currentText.replaceRange(selection.start, selection.end, text);
      widget.controller.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: selection.start + text.length),
      );
    } else {
      widget.controller.text = currentText.isEmpty ? text : '$currentText\n$text';
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).asData?.value;

    AiModel? getActiveModel() {
      if (settings == null || settings.models.isEmpty) return null;
      final activeId = widget.modelId ?? settings.defaultModelId;
      if (activeId.isNotEmpty) {
        final found = settings.models.firstWhere(
          (m) => m.id == activeId,
          orElse: () => settings.models.first,
        );
        return found;
      }
      return settings.models.first;
    }

    final defaultModel = getActiveModel();
    final hasModel = defaultModel != null;
    final hasAttachments = _activeAttachments.isNotEmpty;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      decoration: BoxDecoration(color: context.appColors.bg),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Attachment Preview Pill Bar
              if (hasAttachments) ...[
                _buildAttachmentPreviewBar(),
                const SizedBox(height: 8),
              ],
              CardBoxComposer(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                  child: Column(
                    children: [
                      TextField(
                        controller: widget.controller,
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
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: Icon(Icons.attach_file, size: 22, color: context.appColors.textPrimary),
                            onPressed: () => showAttachSheet(
                              context,
                              onAttachmentAdded: _addAttachment,
                              onPromptPicked: _appendPrompt,
                            ),
                          ),
                          InkWell(
                            onTap: () => showModelPickerSheet(
                              context,
                              selectedModelId: widget.modelId,
                              onModelSelected: widget.onModelSelected,
                            ),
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
                                  if (defaultModel != null) ...[
                                    ProviderDot(
                                      slug: defaultModel.providerSlug,
                                      letter: defaultModel.providerSlug.isNotEmpty
                                          ? defaultModel.providerSlug[0].toUpperCase()
                                          : '?',
                                      size: 16,
                                      radius: 4,
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  SizedBox(
                                    width: 100,
                                    child: Text(
                                      defaultModel?.name ?? 'No model selected',
                                      style: AppText.medium(size: 13, color: context.appColors.textMuted),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(Icons.expand_more, size: 18, color: context.appColors.textMuted),
                                ],
                              ),
                            ),
                          ),
                          const Spacer(),
                          widget.isStreaming
                              ? _StopButton(onTap: widget.onStop ?? () {})
                              : _SendButton(
                                  enabled: (widget.controller.text.trim().isNotEmpty || hasAttachments) && hasModel,
                                  onTap: () async {
                                    final t = widget.controller.text.trim();
                                    final attachmentsCopy = List<MessagePart>.from(_activeAttachments);
                                    
                                    widget.controller.clear();
                                    setState(() {
                                      _activeAttachments.clear();
                                    });
                                    FocusScope.of(context).unfocus();
                                    
                                    await widget.onSend(t, attachmentsCopy);
                                  },
                                  onDisabledTap: () {
                                    final hasTextOrAttachment = widget.controller.text.trim().isNotEmpty || hasAttachments;
                                    if (!hasModel && hasTextOrAttachment) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Please select a model or add a provider first.'),
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    }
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

  Widget _buildAttachmentPreviewBar() {
    return SizedBox(
      height: 66,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _activeAttachments.length,
        itemBuilder: (ctx, i) {
          final p = _activeAttachments[i];
          if (p is ImagePart) {
            return _buildImagePreview(p, i);
          } else if (p is FilePart) {
            return _buildFilePreview(p, i);
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildImagePreview(ImagePart p, int index) {
    Widget imageWidget;
    try {
      final base64Data = p.uri.split('base64,').last;
      final bytes = base64Decode(base64Data);
      imageWidget = ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.memory(bytes, fit: BoxFit.cover, width: 56, height: 56),
      );
    } catch (_) {
      imageWidget = Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: context.appColors.surfaceTint,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.broken_image, size: 24),
      );
    }

    return Stack(
      children: [
        Container(
          margin: const EdgeInsets.only(right: 12, top: 4, left: 4),
          decoration: BoxDecoration(
            border: Border.all(color: context.appColors.dividerSoft, width: 0.5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: imageWidget,
        ),
        Positioned(
          top: 0,
          right: 6,
          child: GestureDetector(
            onTap: () => _removeAttachment(index),
            child: CircleAvatar(
              radius: 9,
              backgroundColor: context.appColors.textPrimary,
              child: const Icon(Icons.close, size: 11, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilePreview(FilePart p, int index) {
    return Stack(
      children: [
        Container(
          margin: const EdgeInsets.only(right: 12, top: 4, left: 4),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          constraints: const BoxConstraints(maxWidth: 160),
          decoration: BoxDecoration(
            color: context.appColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.appColors.dividerSoft),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.insert_drive_file_outlined, size: 22, color: context.appColors.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      p.name,
                      style: AppText.medium(size: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${(p.sizeBytes / 1024).toStringAsFixed(1)} KB',
                      style: AppText.caption().copyWith(fontSize: 9),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Positioned(
          top: 0,
          right: 6,
          child: GestureDetector(
            onTap: () => _removeAttachment(index),
            child: CircleAvatar(
              radius: 9,
              backgroundColor: context.appColors.textPrimary,
              child: const Icon(Icons.close, size: 11, color: Colors.white),
            ),
          ),
        ),
      ],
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

class _SendButton extends StatelessWidget {
  final bool enabled;
  final VoidCallback onTap;
  final VoidCallback? onDisabledTap;
  const _SendButton({required this.enabled, required this.onTap, this.onDisabledTap});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : onDisabledTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: enabled ? context.appColors.accent : context.appColors.divider,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: const Icon(Icons.arrow_upward, size: 20, color: Colors.white),
      ),
    );
  }
}

class _StopButton extends StatelessWidget {
  final VoidCallback onTap;
  const _StopButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: context.appColors.accent,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: const Icon(Icons.stop, size: 20, color: Colors.white),
      ),
    );
  }
}
