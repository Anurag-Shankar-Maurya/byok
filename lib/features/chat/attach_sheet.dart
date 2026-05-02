import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';

void showAttachSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => const AttachSheet(),
  );
}

class AttachSheet extends StatelessWidget {
  const AttachSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const BottomSheetHandle(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Text('Attach', style: AppText.medium(size: 18)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: const [
                _GridButton(emoji: '📷', label: 'Camera'),
                _GridButton(emoji: '🖼', label: 'Photo'),
                _GridButton(emoji: '📄', label: 'File'),
                _GridButton(emoji: '📋', label: 'Clipboard'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: context.appColors.dividerSofter, indent: 20, endIndent: 20),
          const SizedBox(height: 4),
          _Row(icon: Symbols.edit, title: 'Continue from clipboard', subtitle: 'Paste 1.2k characters'),
          _Row(icon: Symbols.chat_bubble_outline, title: 'Reply with template', subtitle: 'Choose from saved prompts'),
          _Row(icon: Symbols.settings, title: 'Use a tool', subtitle: 'Web search, code interpreter…'),
        ],
      ),
    );
  }
}

class _GridButton extends StatelessWidget {
  final String emoji, label;
  const _GridButton({required this.emoji, required this.label});
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          children: [
            Container(
              height: 56,
              decoration: BoxDecoration(color: context.appColors.bg, borderRadius: BorderRadius.circular(16)),
              alignment: Alignment.center,
              child: Text(emoji, style: const TextStyle(fontSize: 24)),
            ),
            const SizedBox(height: 8),
            Text(label, style: AppText.body(size: 12)),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  const _Row({required this.icon, required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: context.appColors.infoBg, borderRadius: BorderRadius.circular(10)),
            alignment: Alignment.center,
            child: Icon(icon, size: 20, color: context.appColors.accent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.medium(size: 15)),
                const SizedBox(height: 2),
                Text(subtitle, style: AppText.caption()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
