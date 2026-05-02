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
  bool _streaming = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final params = GoRouterState.of(context).uri.queryParameters;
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
    await _streamReply();
  }

  Future<void> _streamReply() async {
    final c = _chat();
    if (c == null) return;
    final settings = ref.read(settingsProvider).asData?.value;
    if (settings == null) return;

    final providerSlug = c.modelId.split(':').first;
    final keys = ref.read(keysProvider).asData?.value ?? [];
    final apiKey = keys.firstWhere((k) => k.providerSlug == providerSlug,
        orElse: () => ApiKey(providerSlug: providerSlug, key: ''));
    final catalog = ref.read(providerCatalogProvider).asData?.value;
    final provider = catalog?.bySlug(providerSlug);
    if (provider == null || apiKey.key.isEmpty) {
      c.messages.add(Message(
        id: const Uuid().v4(),
        role: MessageRole.error,
        content: 'No API key configured for $providerSlug. Add one in Settings.',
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
      ))) {
        if (chunk.errorMessage != null && chunk.statusCode == 429) {
          c.messages.removeLast();
          c.messages.add(Message(
            id: const Uuid().v4(),
            role: MessageRole.error,
            content: 'Rate limit hit\n${provider.displayName} returned 429 too_many_requests. Try again in a moment, or switch model.',
          ));
          break;
        } else if (chunk.errorMessage != null) {
          c.messages.removeLast();
          c.messages.add(Message(
            id: const Uuid().v4(),
            role: MessageRole.error,
            content: '${provider.displayName} error: ${chunk.errorMessage}',
          ));
          break;
        }
        if (chunk.deltaText != null) {
          assistant.content += chunk.deltaText!;
          if (mounted) setState(() {});
          _scrollToEnd();
        }
        if (chunk.done) break;
      }
    } catch (e) {
      assistant.content += '\n[error: $e]';
    }
    if (mounted) setState(() => _streaming = false);
    await ref.read(chatsProvider.notifier).upsert(c);
  }

  void _scrollToEnd() {
    if (!_scroll.hasClients) return;
    _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final c = _chat();
    if (c == null) return const Scaffold(body: Center(child: Text('Chat not found')));
    final settings = ref.watch(settingsProvider).asData?.value;
    final modelName = settings?.models.firstWhere(
          (m) => m.id == c.modelId,
          orElse: () => AiModel(id: c.modelId, name: c.modelId, providerSlug: c.modelId.split(':').first),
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
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                  final m = c.messages[i - 1];
                  return _bubble(m, isLast: i == c.messages.length);
                },
              ),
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
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isUser ? context.appColors.accent : context.appColors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser ? 18 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 18),
          ),
          boxShadow: isUser ? null : AppShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _renderContent(m.content, isUser),
            if (!isUser && _streaming && isLast) ...[
              const SizedBox(height: 4),
              const BlinkingCursor(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _renderContent(String text, bool isUser) {
    final parts = text.split('```');
    final children = <Widget>[];
    for (var i = 0; i < parts.length; i++) {
      if (i.isOdd) {
        // code block
        var code = parts[i];
        final firstLineEnd = code.indexOf('\n');
        if (firstLineEnd != -1 && firstLineEnd < 30) code = code.substring(firstLineEnd + 1);
        children.add(Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.codeBg, borderRadius: BorderRadius.circular(10)),
          child: Text(code.trimRight(), style: AppText.mono(size: 12, color: AppColors.codeText)),
        ));
      } else if (parts[i].isNotEmpty) {
        children.add(Text(parts[i], style: AppText.body(size: 15, color: isUser ? Colors.white : context.appColors.textPrimary, h: 1.4)));
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: children);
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
