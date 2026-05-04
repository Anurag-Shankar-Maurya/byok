import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:uuid/uuid.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/adapters.dart';
import '../../state/providers.dart';
import 'composer.dart';
import 'markdown_renderer.dart';
import '../drawer/byok_drawer.dart';

import 'model_picker_sheet.dart';

class ChatPage extends ConsumerStatefulWidget {
  final String chatId;
  const ChatPage({super.key, required this.chatId});
  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> {
  final _composer = TextEditingController();
  final _scroll = ScrollController();
  bool _streaming = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _applyScrollRule(animate: false);
      final params = GoRouterState.of(context).uri.queryParameters;
      if (params['send'] == '1') {
        _maybeStreamLastUserMessage();
      }
    });
  }

  @override
  void didUpdateWidget(ChatPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.chatId != widget.chatId) {
      _composer.clear();
      _streaming = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _applyScrollRule(animate: false);
      });
    }
  }

  @override
  void dispose() {
    _composer.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Chat? _chat() {
    final list = ref.read(chatsProvider).asData?.value ?? [];
    final i = list.indexWhere((c) => c.id == widget.chatId);
    return i == -1 ? null : list[i];
  }

  Future<void> _maybeStreamLastUserMessage() async {
    final c = _chat();
    if (c == null || c.messages.isEmpty) return;
    if (c.messages.last.role != MessageRole.user) return;
    await _streamReply();
  }

  Future<void> _send(String text) async {
    final c = _chat();
    if (c == null) return;
    c.messages.add(Message(id: const Uuid().v4(), role: MessageRole.user, content: text));
    await ref.read(chatsProvider.notifier).upsert(c);
    FocusManager.instance.primaryFocus?.unfocus();
    _applyScrollRule();
    await _streamReply();
  }

  Future<void> _streamReply() async {
    final c = _chat();
    if (c == null) return;

    final settings = await ref.read(settingsProvider.future);
    final keys = await ref.read(keysProvider.future);
    final catalog = await ref.read(providerCatalogProvider.future);

    final keyId = c.modelId.split(':').first;
    final apiKey = keys.firstWhere((k) => k.id == keyId,
        orElse: () => ApiKey(id: '', providerSlug: '', key: ''));
    final provider = catalog.bySlug(apiKey.providerSlug);

    if (provider == null || apiKey.key.isEmpty) {
      c.messages.add(Message(
        id: const Uuid().v4(),
        role: MessageRole.error,
        content: 'No API key found for this model. Add or re-add the provider in Settings.',
      ));
      await ref.read(chatsProvider.notifier).upsert(c);
      return;
    }

    final adapter = AdapterFactory.forProvider(provider);
    final assistant = Message(id: const Uuid().v4(), role: MessageRole.assistant, content: '');
    c.messages.add(assistant);
    setState(() => _streaming = true);
    await ref.read(chatsProvider.notifier).upsert(c);

    try {
      await for (final chunk in adapter.stream(ChatRequest(
        modelId: c.modelId,
        systemPrompt: settings.systemPrompt,
        messages: c.messages.where((m) => m != assistant).toList(),
        apiKey: apiKey.key,
        baseUrl: provider.baseUrl,
        systemPromptEnabled: settings.systemPromptEnabled,
      ))) {
        if (chunk.errorMessage != null && chunk.statusCode == 429) {
          c.messages.removeLast();
          c.messages.add(Message(
            id: const Uuid().v4(),
            role: MessageRole.error,
            content: 'Rate limit hit\n${provider.displayName} returned 429 too_many_requests. Try again in a moment, or switch model.',
          ));
          await ref.read(chatsProvider.notifier).upsert(c);
          break;
        } else if (chunk.errorMessage != null) {
          c.messages.removeLast();
          c.messages.add(Message(
            id: const Uuid().v4(),
            role: MessageRole.error,
            content: '${provider.displayName} error: ${chunk.errorMessage}',
          ));
          await ref.read(chatsProvider.notifier).upsert(c);
          break;
        }
        if (chunk.deltaText != null) {
          assistant.content += chunk.deltaText!;
          await ref.read(chatsProvider.notifier).upsert(c);
          if (mounted) setState(() {});
        }
        if (chunk.done) break;
      }
    } catch (e) {
      assistant.content += '\n[error: $e]';
    }
    if (mounted) setState(() => _streaming = false);
    await ref.read(chatsProvider.notifier).upsert(c);
  }

  Future<void> _applyScrollRule({bool animate = true}) async {
    if (!mounted || !_scroll.hasClients) return;
    
    // Check if we have any user messages to anchor to.
    final c = _chat();
    if (c == null || !c.messages.any((m) => m.role == MessageRole.user)) return;

    // Wait for the viewport to have valid dimensions before jumping.
    // If layout failed or hasn't run, position.hasContentDimensions will be false.
    if (!_scroll.position.hasContentDimensions) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || !_scroll.hasClients || !_scroll.position.hasContentDimensions) return;
    }

    if (animate) {
      await _scroll.animateTo(
        0.0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    } else {
      _scroll.jumpTo(0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(keysProvider);
    final c = _chat();
    if (c == null) return const Scaffold(body: Center(child: Text('Chat not found')));

    final messages = c.messages;
    final anchorIdx = messages.lastIndexWhere((m) => m.role == MessageRole.user);
    final effectiveAnchorIdx = anchorIdx == -1 ? 0 : anchorIdx;

    final history = messages.sublist(0, effectiveAnchorIdx);
    final active = messages.sublist(effectiveAnchorIdx);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        context.go('/home');
      },
      child: Scaffold(
        backgroundColor: context.appColors.bg,
        drawer: const ByokDrawer(),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Column(
                children: [
                  _topBar(c),
                  Expanded(
                    child: CustomScrollView(
                      controller: _scroll,
                      center: const ValueKey('active-area'),
                      anchor: 0.0,
                      physics: const ClampingScrollPhysics(),
                      slivers: [
                        // History grows upwards from the anchor.
                        SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (ctx, i) {
                              if (i == history.length) return _header(c);
                              return _bubble(history[history.length - 1 - i], hPadding: 16);
                            },
                            childCount: history.length + 1,
                          ),
                        ),
                        // The anchor message and everything after it.
                        SliverList(
                          key: const ValueKey('active-area'),
                          delegate: SliverChildBuilderDelegate(
                            (ctx, i) => _bubble(active[i], isLast: i == active.length - 1, hPadding: 16),
                            childCount: active.length,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Composer(controller: _composer, onSend: _send),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(Chat c) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 12),
      child: Center(
        child: Text(
          'TODAY · ${TimeOfDay.fromDateTime(c.createdAt).format(context)}',
          style: AppText.caption().copyWith(letterSpacing: 0.5),
        ),
      ),
    );
  }

  Widget _topBar(Chat chat) {
    return SizedBox(
      height: 60,
      child: Row(
        children: [
          Builder(builder: (c) => IconButton(
            icon: Icon(Symbols.menu, size: 26, color: context.appColors.textPrimary),
            onPressed: () => Scaffold.of(c).openDrawer(),
          )),
          Expanded(
            child: Center(
              child: Text(chat.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.medium(size: 16, color: context.appColors.textPrimary)),
            ),
          ),
          IconButton(
              icon: Icon(Symbols.chat_bubble, size: 24, color: context.appColors.textPrimary),
              onPressed: () => context.go('/home')),
          IconButton(
              icon: Icon(Symbols.settings, size: 24, color: context.appColors.textPrimary),
              onPressed: () => context.push('/settings')),
        ],
      ),
    );
  }

  Widget _bubble(Message m, {bool isLast = false, double hPadding = 0}) {
    if (m.role == MessageRole.error) return Padding(padding: EdgeInsets.symmetric(horizontal: hPadding), child: _errorBubble(m));
    final isUser = m.role == MessageRole.user;
    final isLandscape = MediaQuery.orientationOf(context) == Orientation.landscape;

    Widget content;
    if (isUser) {
      content = Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * (isLandscape ? 0.6 : 0.78)),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: context.appColors.accent,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: const Radius.circular(18),
              bottomRight: const Radius.circular(4),
            ),
          ),
          child: _renderContent(m.content, isUser),
        ),
      );
    } else {
      content = Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _renderContent(m.content, isUser),
            if (_streaming && isLast) ...[
              const SizedBox(height: 8),
              const BlinkingCursor(),
            ],
          ],
        ),
      );
    }

    return TweenAnimationBuilder<double>(
      key: ValueKey('anim-${m.id}'),
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 10 * (1 - value)),
            child: child,
          ),
        );
      },
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: hPadding),
        child: content,
      ),
    );
  }

  Widget _renderContent(String text, bool isUser) {
    return MarkdownRenderer(
      text: text,
      isUser: isUser,
    );
  }

  Widget _errorBubble(Message m) {
    final lines = m.content.split('\n');
    final isLandscape = MediaQuery.orientationOf(context) == Orientation.landscape;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * (isLandscape ? 0.7 : 0.85)),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.appColors.dangerBg,
          border: Border.all(color: context.appColors.dangerBorder),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(4),
            bottomRight: Radius.circular(18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('⚠ '),
                Flexible(child: Text(lines.first, style: AppText.medium(size: 14, color: context.appColors.dangerText))),
              ],
            ),
            if (lines.length > 1) ...[
              const SizedBox(height: 6),
              Text(lines.sublist(1).join('\n'),
                  style: AppText.body(size: 14, color: context.appColors.dangerText2, h: 1.45)),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                InkWell(
                  onTap: _streamReply,
                  child: _errBtn('↻ Retry'),
                ),
                InkWell(
                  onTap: () => showModelPickerSheet(
                    context,
                    onModelSelected: (AiModel m) async {
                      final chat = _chat();
                      if (chat != null) {
                        chat.modelId = m.id;
                        await ref.read(chatsProvider.notifier).upsert(chat);
                        _streamReply();
                      }
                    },
                  ),
                  child: _errBtn('Switch model'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _errBtn(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.appColors.dangerBorder),
      ),
      child: Text(label, style: AppText.medium(size: 13, color: context.appColors.dangerText)),
    );
  }
}
