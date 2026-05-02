import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../state/providers.dart';

class ByokDrawer extends ConsumerStatefulWidget {
  const ByokDrawer({super.key});
  @override
  ConsumerState<ByokDrawer> createState() => _ByokDrawerState();
}

class _ByokDrawerState extends ConsumerState<ByokDrawer> {
  final _searchCtrl = TextEditingController();
  bool _searching = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chats = ref.watch(chatsProvider).asData?.value ?? [];
    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? chats
        : chats.where((c) => c.title.toLowerCase().contains(query)).toList();

    return Drawer(
      backgroundColor: context.appColors.bg,
      width: MediaQuery.of(context).size.width * 0.85,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              _searchRow(),
              const SizedBox(height: 14),
              if (!_searching) ...[
                SizedBox(
                  width: 196,
                  child: PrimaryPillButton(
                    label: 'New Chat',
                    icon: Symbols.add,
                    height: 54,
                    onTap: () async {
                      final settings = ref.read(settingsProvider).asData?.value;
                      if (settings == null) return;
                      Navigator.of(context).pop();
                      final c = await ref.read(chatsProvider.notifier).create(settings.defaultModelId);
                      if (mounted) context.push('/chat/${c.id}');
                    },
                  ),
                ),
                const SizedBox(height: 18),
                _navRow(Symbols.settings, 'Settings', onTap: () {
                  Navigator.of(context).pop();
                  context.push('/settings');
                }),
                _navRow(Symbols.chat_bubble, 'Chats'),
                const SizedBox(height: 12),
              ],
              Expanded(child: _chatList(filtered)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _searchRow() {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: _searching ? context.appColors.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        boxShadow: _searching ? AppShadows.card : null,
      ),
      child: Row(
        children: [
          Icon(Symbols.search, size: 24, color: _searching ? context.appColors.accent : context.appColors.textPlaceholder),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              onTap: () => setState(() => _searching = true),
              onChanged: (_) => setState(() {}),
              style: AppText.medium(size: 18, color: _searching ? context.appColors.textPrimary : context.appColors.textPlaceholder),
              decoration: InputDecoration(
                hintText: 'Search for chats',
                hintStyle: TextStyle(color: context.appColors.textPlaceholder),
                border: InputBorder.none,
                isCollapsed: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
          if (_searching)
            IconButton(
              icon: const Icon(Symbols.close, size: 22),
              onPressed: () {
                _searchCtrl.clear();
                setState(() => _searching = false);
                FocusScope.of(context).unfocus();
              },
            ),
        ],
      ),
    );
  }

  Widget _navRow(IconData icon, String label, {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            const SizedBox(width: 8),
            Icon(icon, size: 26, color: context.appColors.textPrimary),
            const SizedBox(width: 16),
            Expanded(child: Text(label, style: AppText.medium(size: 18, color: context.appColors.textPrimary))),
            Icon(Symbols.chevron_right, size: 26, color: context.appColors.textPlaceholder),
          ],
        ),
      ),
    );
  }

  Widget _chatList(List<Chat> chats) {
    if (chats.isEmpty) {
      return Center(
        child: Text('No chats yet', style: AppText.muted()),
      );
    }
    chats.sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: context.appColors.bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: ListView.separated(
        itemCount: chats.length,
        separatorBuilder: (_, __) => const SizedBox(height: 4),
        itemBuilder: (_, i) {
          final c = chats[i];
          return Material(
            color: context.appColors.surface,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () {
                Navigator.of(context).pop();
                context.push('/chat/${c.id}');
              },
              onLongPress: () => _onLongPress(c),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(c.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(size: 16, color: context.appColors.textMuted)),
                    ),
                    if (c.pinned) Icon(Symbols.keep, size: 18, color: context.appColors.textMuted),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _onLongPress(Chat c) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: context.appColors.divider,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.only(bottom: 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BottomSheetHandle(),
            _action(Symbols.keep, c.pinned ? 'Unpin' : 'Pin', () => Navigator.pop(context, 'pin')),
            _action(Symbols.edit, 'Rename', () => Navigator.pop(context, 'rename')),
            _action(Symbols.delete, 'Delete', () => Navigator.pop(context, 'delete'), danger: true),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    if (action == 'pin') ref.read(chatsProvider.notifier).togglePin(c.id);
    if (action == 'rename') _renameDialog(c);
    if (action == 'delete') _deleteConfirm(c);
  }

  Widget _action(IconData icon, String label, VoidCallback onTap, {bool danger = false}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 24, color: danger ? context.appColors.danger : context.appColors.textPrimary),
            const SizedBox(width: 16),
            Text(label, style: AppText.medium(size: 18, color: danger ? context.appColors.danger : context.appColors.textPrimary)),
          ],
        ),
      ),
    );
  }

  Future<void> _renameDialog(Chat c) async {
    final ctrl = TextEditingController(text: c.title);
    final result = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Rename chat'),
        content: TextField(controller: ctrl, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, ctrl.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) {
      await ref.read(chatsProvider.notifier).rename(c.id, result);
    }
  }

  Future<void> _deleteConfirm(Chat c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        backgroundColor: context.appColors.surface,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(color: context.appColors.dangerBg, borderRadius: BorderRadius.circular(16)),
                alignment: Alignment.center,
                child: Icon(Symbols.delete, color: context.appColors.danger, size: 28),
              ),
              const SizedBox(height: 14),
              Text('Delete this chat?', style: AppText.medium(size: 20)),
              const SizedBox(height: 8),
              Text(
                '"${c.title}" and all its messages will be removed from this device.\nThis cannot be undone.',
                textAlign: TextAlign.center,
                style: AppText.body(size: 14, color: context.appColors.textMuted, h: 1.45),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(child: SecondaryPillButton(label: 'Cancel', onTap: () => Navigator.pop(context, false), height: 48)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      onTap: () => Navigator.pop(context, true),
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: context.appColors.danger,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        alignment: Alignment.center,
                        child: Text('Delete', style: AppText.medium(size: 15, color: Colors.white)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (ok == true) {
      await ref.read(chatsProvider.notifier).delete(c.id);
    }
  }
}
