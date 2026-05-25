import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/tokens.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import 'model_picker_sheet.dart';
import 'attach_sheet.dart';

class Composer extends ConsumerWidget {
  final TextEditingController controller;
  final Future<void> Function(String text) onSend;
  const Composer({
    super.key,
    required this.controller,
    required this.onSend,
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
                            icon: Icon(Icons.attach_file, size: 22, color: context.appColors.textPrimary),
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
                                  Icon(Icons.expand_more, size: 18, color: context.appColors.textMuted),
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
        child: const Icon(Icons.arrow_upward, size: 20, color: Colors.white),
      ),
    );
  }
}
