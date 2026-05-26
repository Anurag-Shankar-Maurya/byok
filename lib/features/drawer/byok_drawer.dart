import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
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

  void _navigateSafe(VoidCallback onNavigate) {
    Navigator.of(context).pop();
    Future.delayed(const Duration(milliseconds: 280), () {
      if (mounted) {
        onNavigate();
      }
    });
  }

  Map<String, List<Chat>> _groupChats(List<Chat> chats) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final sevenDaysAgo = today.subtract(const Duration(days: 7));
    final thirtyDaysAgo = today.subtract(const Duration(days: 30));

    final Map<String, List<Chat>> groups = {
      'Pinned': [],
      'Today': [],
      'Yesterday': [],
      'Previous 7 Days': [],
      'Previous 30 Days': [],
      'Older': [],
    };

    for (final chat in chats) {
      if (chat.pinned) {
        groups['Pinned']!.add(chat);
        continue;
      }

      final chatDate = chat.updatedAt;
      final compareDate = DateTime(chatDate.year, chatDate.month, chatDate.day);

      if (compareDate == today) {
        groups['Today']!.add(chat);
      } else if (compareDate == yesterday) {
        groups['Yesterday']!.add(chat);
      } else if (compareDate.isAfter(sevenDaysAgo)) {
        groups['Previous 7 Days']!.add(chat);
      } else if (compareDate.isAfter(thirtyDaysAgo)) {
        groups['Previous 30 Days']!.add(chat);
      } else {
        groups['Older']!.add(chat);
      }
    }

    // Remove empty groups
    groups.removeWhere((key, list) => list.isEmpty);
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final chats = ref.watch(chatsProvider).asData?.value ?? [];
    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? chats
        : chats.where((c) => c.title.toLowerCase().contains(query)).toList();

    String? activeChatId;
    try {
      final routePath = GoRouterState.of(context).uri.path;
      final match = RegExp(r'^/chat/([^/]+)').firstMatch(routePath);
      activeChatId = match?.group(1);
    } catch (_) {}

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Drawer(
        backgroundColor: context.appColors.bg,
        width: (MediaQuery.of(context).size.width * 0.85).clamp(280.0, 340.0),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _headerRow(),
                const SizedBox(height: 8),
                _searchRow(),
                const SizedBox(height: 12),
                PrimaryPillButton(
                  label: 'New Chat',
                  icon: Icons.add,
                  height: 48,
                  onTap: () => _navigateSafe(() => context.go('/home')),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: _chatList(filtered, activeChatId),
                ),
                const SizedBox(height: 8),
                _bottomDeck(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _headerRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          const ByokLogo(size: 28, radius: 8, glyphSize: 14, heroTag: null),
          const SizedBox(width: 10),
          Text(
            'BYOK',
            style: AppText.medium(
              size: 18,
              color: context.appColors.textPrimary,
            ).copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 8),
          FutureBuilder<PackageInfo>(
            future: PackageInfo.fromPlatform(),
            builder: (_, snap) {
              final version = snap.data?.version ?? '1.0.1';
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: context.appColors.dividerSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'v$version',
                  style: AppText.mono(
                    size: 10,
                    color: context.appColors.textPlaceholder,
                  ),
                ),
              );
            },
          ),
          const Spacer(),
          IconButton(
            icon: Icon(Icons.menu_open, color: context.appColors.textPlaceholder),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _searchRow() {
    final showBg = _searching || _searchCtrl.text.isNotEmpty;
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: context.appColors.surfaceTint,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: showBg ? context.appColors.accent.withValues(alpha: 0.3) : context.appColors.dividerSoft,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.search,
            size: 20,
            color: showBg ? context.appColors.accent : context.appColors.textPlaceholder,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              onTap: () => setState(() => _searching = true),
              onChanged: (_) => setState(() {}),
              style: AppText.body(
                size: 15,
                color: context.appColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Search chats...',
                hintStyle: TextStyle(
                  color: context.appColors.textPlaceholder.withValues(alpha: 0.8),
                  fontSize: 14,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (_searching || _searchCtrl.text.isNotEmpty)
            IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
              icon: Icon(Icons.close, size: 18, color: context.appColors.textPlaceholder),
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

  Widget _chatList(List<Chat> chats, String? activeChatId) {
    if (chats.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _searchCtrl.text.isNotEmpty ? Icons.search_off : Icons.chat_bubble_outline,
                size: 40,
                color: context.appColors.textPlaceholder.withValues(alpha: 0.6),
              ),
              const SizedBox(height: 12),
              Text(
                _searchCtrl.text.isNotEmpty ? 'No matches found' : 'No chats yet',
                style: AppText.muted(size: 15),
              ),
            ],
          ),
        ),
      );
    }

    // Sort by updatedAt descending
    final sortedChats = List<Chat>.from(chats)
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    final grouped = _groupChats(sortedChats);
    final List<dynamic> listItems = [];
    grouped.forEach((groupName, chatList) {
      listItems.add(groupName);
      listItems.addAll(chatList);
    });

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: listItems.length,
      itemBuilder: (context, index) {
        final item = listItems[index];
        if (item is String) {
          return Padding(
            padding: const EdgeInsets.only(left: 8, top: 16, bottom: 6),
            child: Text(
              item.toUpperCase(),
              style: AppText.sectionLabel(color: context.appColors.textPlaceholder).copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.0,
              ),
            ),
          );
        } else if (item is Chat) {
          return _chatItem(item, activeChatId);
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _chatItem(Chat c, String? activeChatId) {
    final isActive = c.id == activeChatId;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: isActive 
            ? context.appColors.accent.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _navigateSafe(() => context.go('/chat/${c.id}')),
          onLongPress: () => _onLongPress(c),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                if (isActive) ...[
                  Container(
                    width: 3.5,
                    height: 16,
                    decoration: BoxDecoration(
                      color: context.appColors.accent,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                ] else ...[
                  const SizedBox(width: 4),
                ],
                
                Expanded(
                  child: Text(
                    c.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                      size: 15,
                      color: isActive ? context.appColors.accent : context.appColors.textMuted,
                      w: isActive ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                
                if (c.pinned)
                  Icon(
                    Icons.push_pin_outlined,
                    size: 16,
                    color: isActive 
                        ? context.appColors.accent
                        : context.appColors.textPlaceholder.withValues(alpha: 0.6),
                  ),
                  
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                  icon: Icon(
                    Icons.more_horiz,
                    size: 18,
                    color: isActive 
                        ? context.appColors.accent.withValues(alpha: 0.8)
                        : context.appColors.textPlaceholder.withValues(alpha: 0.5),
                  ),
                  onPressed: () => _onLongPress(c),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _onLongPress(Chat c) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: context.appColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.only(bottom: 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BottomSheetHandle(),
            _action(c.pinned ? Icons.push_pin_outlined : Icons.push_pin, c.pinned ? 'Unpin Chat' : 'Pin Chat', () => Navigator.pop(context, 'pin')),
            _action(Icons.edit_outlined, 'Rename Chat', () => Navigator.pop(context, 'rename')),
            _action(Icons.delete_outline, 'Delete Chat', () => Navigator.pop(context, 'delete'), danger: true),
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(
                  icon, 
                  size: 22, 
                  color: danger 
                      ? context.appColors.danger 
                      : context.appColors.textPrimary,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label, 
                    style: AppText.body(
                      size: 16, 
                      color: danger 
                          ? context.appColors.danger 
                          : context.appColors.textPrimary,
                      w: FontWeight.w500,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 16,
                  color: danger 
                      ? context.appColors.danger.withValues(alpha: 0.5)
                      : context.appColors.textPlaceholder.withValues(alpha: 0.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _renameDialog(Chat c) async {
    final chatsNotifier = ref.read(chatsProvider.notifier);
    final ctrl = TextEditingController(text: c.title);
    final result = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: context.appColors.surface,
        title: const Text('Rename chat'),
        content: TextField(
          controller: ctrl, 
          autofocus: true,
          style: AppText.body(size: 16, color: context.appColors.textPrimary),
          decoration: InputDecoration(
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: context.appColors.accent),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), 
            child: Text('Cancel', style: TextStyle(color: context.appColors.textPlaceholder)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, ctrl.text.trim()), 
            child: Text('Save', style: TextStyle(color: context.appColors.accent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) {
      await chatsNotifier.rename(c.id, result);
    }
  }

  Future<void> _deleteConfirm(Chat c) async {
    final chatsNotifier = ref.read(chatsProvider.notifier);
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
                child: Icon(Icons.delete_outline, color: context.appColors.danger, size: 28),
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
      await chatsNotifier.delete(c.id);
    }
  }

  Widget _bottomDeck() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(
          color: context.appColors.dividerSoft,
          height: 1,
          thickness: 1,
        ),
        const SizedBox(height: 8),
        _bottomActionRow(
          Icons.vpn_key_outlined,
          'API Keys & Providers',
          onTap: () => _navigateSafe(() => context.push('/settings/keys')),
        ),
        _bottomActionRow(
          Icons.settings_outlined,
          'App Settings',
          onTap: () => _navigateSafe(() => context.push('/settings')),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _bottomActionRow(IconData icon, String label, {required VoidCallback onTap}) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Icon(
                icon,
                size: 22,
                color: context.appColors.textMuted,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: AppText.body(
                    size: 15,
                    color: context.appColors.textPrimary,
                    w: FontWeight.w500,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: context.appColors.textPlaceholder.withValues(alpha: 0.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
