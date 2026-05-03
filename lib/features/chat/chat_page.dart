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

class ChatPage extends ConsumerStatefulWidget {
  final String chatId;
  const ChatPage({super.key, required this.chatId});
  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> {
  final _composer = TextEditingController();
  final _scroll = ScrollController();
  final _viewportKey = GlobalKey();
  final _lastUserKey = GlobalKey();
  final _lastAiKey = GlobalKey();
  bool _streaming = false;
  double _bottomSlack = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final params = GoRouterState.of(context).uri.queryParameters;
      _applyScrollRule(animate: false);
      if (params['send'] == '1') {
        _maybeStreamLastUserMessage();
      }
    });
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

    // Await all async providers so we don't read empty/null while still loading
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
          _adjustBottomSlack();
        }
        if (chunk.done) break;
      }
    } catch (e) {
      assistant.content += '\n[error: $e]';
    }
    if (mounted) setState(() => _streaming = false);
    await ref.read(chatsProvider.notifier).upsert(c);
  }

  void _adjustBottomSlack() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final viewportCtx = _viewportKey.currentContext;
      final userCtx = _lastUserKey.currentContext;
      if (viewportCtx == null || userCtx == null) return;
      final vBox = viewportCtx.findRenderObject() as RenderBox;
      final uBox = userCtx.findRenderObject() as RenderBox;
      final vTopY = vBox.localToGlobal(Offset.zero).dy;
      final vH = vBox.size.height;
      final uTopY = uBox.localToGlobal(Offset.zero).dy;
      final totalContent = _scroll.position.maxScrollExtent + vH;
      final userTopInContent = _scroll.offset + (uTopY - vTopY);
      final naturalAfterUser = totalContent - userTopInContent - _bottomSlack;
      final desiredSlack = (vH - naturalAfterUser).clamp(0.0, vH);
      if ((desiredSlack - _bottomSlack).abs() > 0.5) {
        setState(() => _bottomSlack = desiredSlack);
      }
    });
  }

  Future<void> _applyScrollRule({bool animate = true}) async {
    // Skip if there is no user message to scroll to (empty/new chat) —
    // otherwise we'd leave a screen-tall blank slack stuck at the bottom.
    final c = _chat();
    if (c == null || !c.messages.any((m) => m.role == MessageRole.user)) {
      if (_bottomSlack != 0) setState(() => _bottomSlack = 0);
      return;
    }

    // Step 1: pump the bottom slack to a full viewport's worth of padding
    // BEFORE we try to find the user-msg key. This guarantees that no matter
    // where the user message sits in the content, there is always enough room
    // below it for it to be scrolled to the viewport top.
    final vH = MediaQuery.of(context).size.height;
    if ((_bottomSlack - vH).abs() > 0.5) {
      setState(() => _bottomSlack = vH);
    }
    await WidgetsBinding.instance.endOfFrame;

    // Step 2: force ListView.builder to realize the last user message by
    // jumping to maxScrollExtent until its key resolves (or we give up).
    for (int i = 0; i < 60; i++) {
      if (!mounted || !_scroll.hasClients) return;
      if (_lastUserKey.currentContext != null) break;
      final m = _scroll.position.maxScrollExtent;
      if (m > 0 && _scroll.offset < m) _scroll.jumpTo(m);
      await WidgetsBinding.instance.endOfFrame;
    }
    final userCtx = _lastUserKey.currentContext;
    if (userCtx == null || !mounted || !_scroll.hasClients) return;

    // Step 3: align the user message's top to the viewport top.
    if (animate) {
      await Scrollable.ensureVisible(
        userCtx,
        alignment: 0.0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    } else {
      await Scrollable.ensureVisible(userCtx, alignment: 0.0);
    }

    // Step 4: trim slack down to the natural value so manual-scroll bounds
    // match the spec (max scroll = user-msg top at vp top in cases 1/2;
    // max scroll = AI bottom at vp bottom in case 3).
    _adjustBottomSlack();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(keysProvider);
    final c = _chat();
    if (c == null) return const Scaffold(body: Center(child: Text('Chat not found')));
    final settings = ref.watch(settingsProvider).asData?.value;
    final modelName = settings?.models.firstWhere(
          (m) => m.id == c.modelId,
          orElse: () => AiModel(id: c.modelId, name: c.modelId, keyId: '', providerSlug: ''),
        ).name ??
        c.modelId;

    return Scaffold(
      backgroundColor: context.appColors.bg,
      drawer: const ByokDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            _topBar(c.title, modelName),
            Expanded(
              child: LayoutBuilder(builder: (ctx, constraints) {
                int? lastUserIdx;
                int? lastAiIdx;
                for (var k = 0; k < c.messages.length; k++) {
                  final r = c.messages[k].role;
                  if (r == MessageRole.user) lastUserIdx = k;
                  if (r == MessageRole.assistant) lastAiIdx = k;
                }
                return ListView.builder(
                  key: _viewportKey,
                  controller: _scroll,
                  physics: const ClampingScrollPhysics(),
                  // Bottom slack ensures the last user msg can always reach the viewport top,
                  // even when total content is shorter than the viewport.
                  padding: EdgeInsets.fromLTRB(16, 12, 16, _bottomSlack),
                  itemCount: c.messages.length + 1,
                  itemBuilder: (_, i) {
                    if (i == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Center(
                          child: Text('TODAY · ${TimeOfDay.fromDateTime(c.createdAt).format(context)}',
                              style: AppText.caption().copyWith(letterSpacing: 0.5)),
                        ),
                      );
                    }
                    final idx = i - 1;
                    final m = c.messages[idx];
                    Key? key;
                    if (idx == lastUserIdx) key = _lastUserKey;
                    else if (idx == lastAiIdx) key = _lastAiKey;
                    return KeyedSubtree(
                      key: key,
                      child: _bubble(m, isLast: i == c.messages.length),
                    );
                  },
                );
              }),
            ),
            Composer(controller: _composer, onSend: _send),
          ],
        ),
      ),
    );
  }

  Widget _topBar(String title, String model) {
    return SizedBox(
      height: 60,
      child: Row(
        children: [
          Builder(builder: (c) => IconButton(
            icon: Icon(Symbols.menu, size: 26, color: context.appColors.textPrimary),
            onPressed: () => Scaffold.of(c).openDrawer(),
          )),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.medium(size: 16, color: context.appColors.textPrimary)),
                const SizedBox(height: 2),
                Text(model, style: AppText.body(size: 11, color: context.appColors.textPlaceholder)),
              ],
            ),
          ),
          IconButton(icon: Icon(Symbols.chat_bubble, size: 24, color: context.appColors.textPrimary), onPressed: () => context.go('/home')),
          IconButton(icon: Icon(Symbols.settings, size: 24, color: context.appColors.textPrimary), onPressed: () => context.push('/settings')),
        ],
      ),
    );
  }

  Widget _bubble(Message m, {bool isLast = false}) {
    if (m.role == MessageRole.error) return _errorBubble(m);
    final isUser = m.role == MessageRole.user;

    if (isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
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
      return Padding(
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
  }

  Widget _renderContent(String text, bool isUser) {
    return MarkdownRenderer(
      text: text,
      isUser: isUser,
    );
  }

  Widget _errorBubble(Message m) {
    final lines = m.content.split('\n');
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.85),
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
                  onTap: () => showModalBottomSheet(context: context, backgroundColor: Colors.transparent, builder: (_) => const SizedBox()),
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
