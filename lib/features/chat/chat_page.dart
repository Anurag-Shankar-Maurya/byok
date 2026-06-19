import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../core/token_counter.dart';
import '../../data/models.dart';
import '../../data/adapters.dart';
import '../../state/providers.dart';
import 'composer.dart';
import 'markdown_renderer.dart';
import '../drawer/byok_drawer.dart';

import 'model_picker_sheet.dart';
import 'thinking_widget.dart';
import 'attachment_widgets.dart';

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
  StreamSubscription<ChatChunk>? _activeSubscription;
  Completer<void>? _streamCompleter;
  Timer? _debounceSaveTimer;
  Chat? _localChat;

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
    _activeSubscription?.cancel();
    _debounceSaveTimer?.cancel();
    super.dispose();
  }

  Chat? _chat() {
    if (_localChat != null && _localChat!.id == widget.chatId) {
      return _localChat;
    }
    final list = ref.read(chatsProvider).asData?.value ?? [];
    final i = list.indexWhere((c) => c.id == widget.chatId);
    if (i != -1) {
      _localChat = list[i];
      return _localChat;
    }
    return null;
  }

  Chat? _watchChat() {
    final list = ref.watch(chatsProvider).asData?.value ?? [];
    final i = list.indexWhere((c) => c.id == widget.chatId);
    if (i == -1) {
      _localChat = null;
      return null;
    }
    final latestChat = list[i];
    if (_localChat == null || _localChat!.id != widget.chatId || !_streaming) {
      _localChat = latestChat;
    }
    return _localChat;
  }

  Future<void> _maybeStreamLastUserMessage() async {
    final c = _chat();
    if (c == null || c.messages.isEmpty) return;
    if (c.messages.last.role != MessageRole.user) return;
    await _streamReply();
  }

  Future<void> _send(String text, [List<MessagePart> attachments = const []]) async {
    final c = _chat();
    if (c == null) return;
    final parts = <MessagePart>[
      if (text.isNotEmpty) TextPart(text),
      ...attachments,
    ];
    c.messages.add(Message(id: const Uuid().v4(), role: MessageRole.user, parts: parts));
    final chatsNotifier = ref.read(chatsProvider.notifier);
    await chatsNotifier.upsert(c);
    if (!mounted) return;
    FocusManager.instance.primaryFocus?.unfocus();
    _applyScrollRule();
    await _streamReply();
  }

  Future<void> _stopStreaming() async {
    if (!_streaming) return;
    _debounceSaveTimer?.cancel();
    if (_activeSubscription != null) {
      await _activeSubscription!.cancel();
      _activeSubscription = null;
    }
    final c = _chat();
    if (c != null) {
      final chatsNotifier = ref.read(chatsProvider.notifier);
      await chatsNotifier.upsert(c);
    }
    if (mounted) {
      setState(() {
        _streaming = false;
      });
    }
    if (_streamCompleter != null && !_streamCompleter!.isCompleted) {
      _streamCompleter!.complete();
    }
  }

  Future<void> _streamReply() async {
    final c = _chat();
    if (c == null) return;

    final chatsNotifier = ref.read(chatsProvider.notifier);
    final settingsFuture = ref.read(settingsProvider.future);
    final keysFuture = ref.read(keysProvider.future);
    final catalogFuture = ref.read(providerCatalogProvider.future);

    final settings = await settingsFuture;
    if (!mounted) return;
    final keys = await keysFuture;
    if (!mounted) return;
    final catalog = await catalogFuture;
    if (!mounted) return;

    final keyId = c.modelId.split(':').first;
    final apiKey = keys.firstWhere((k) => k.id == keyId,
        orElse: () => ApiKey(id: '', providerSlug: '', key: ''));
    final provider = catalog.bySlug(apiKey.providerSlug);

    if (provider == null || apiKey.key.isEmpty) {
      c.messages.add(Message(
        id: const Uuid().v4(),
        role: MessageRole.error,
        parts: [TextPart('No API key found for this model. Add or re-add the provider in Settings.')],
      ));
      await chatsNotifier.upsert(c);
      return;
    }

    final adapter = AdapterFactory.forProvider(provider);
    final assistant = Message(id: const Uuid().v4(), role: MessageRole.assistant, parts: [TextPart('')]);
    c.messages.add(assistant);
    setState(() => _streaming = true);
    await chatsNotifier.upsert(c);

    String rawStreamBuffer = '';
    bool nativeThinkingOpen = false;

    final completer = Completer<void>();
    _streamCompleter = completer;

    _activeSubscription = adapter.stream(ChatRequest(
      modelId: c.modelId,
      systemPrompt: settings.systemPrompt,
      messages: c.messages.where((m) => m != assistant).toList(),
      apiKey: apiKey.key,
      baseUrl: apiKey.baseUrl?.isNotEmpty == true ? apiKey.baseUrl! : provider.baseUrl,
      systemPromptEnabled: settings.systemPromptEnabled,
    )).listen(
      (chunk) {
        if (!mounted) {
          if (!completer.isCompleted) completer.complete();
          return;
        }
        if (chunk.errorMessage != null && chunk.statusCode == 429) {
          c.messages.removeLast();
          c.messages.add(Message(
            id: const Uuid().v4(),
            role: MessageRole.error,
            parts: [TextPart('Rate limit hit\n${provider.displayName} returned 429 too_many_requests. Try again in a moment, or switch model.')],
          ));
          chatsNotifier.upsert(c);
          if (!completer.isCompleted) completer.complete();
          return;
        } else if (chunk.errorMessage != null) {
          c.messages.removeLast();
          c.messages.add(Message(
            id: const Uuid().v4(),
            role: MessageRole.error,
            parts: [TextPart('${provider.displayName} error: ${chunk.errorMessage}')],
          ));
          chatsNotifier.upsert(c);
          if (!completer.isCompleted) completer.complete();
          return;
        }
        if (chunk.thinkingText != null) {
          if (!nativeThinkingOpen) {
            rawStreamBuffer += '<think>\n';
            nativeThinkingOpen = true;
          }
          rawStreamBuffer += chunk.thinkingText!;
        }
        if (chunk.deltaText != null) {
          if (nativeThinkingOpen) {
            rawStreamBuffer += '\n</think>\n';
            nativeThinkingOpen = false;
          }
          rawStreamBuffer += chunk.deltaText!;
        }
        if (chunk.done) {
          if (nativeThinkingOpen) {
            rawStreamBuffer += '\n</think>\n';
            nativeThinkingOpen = false;
          }
        }

        if (chunk.thinkingText != null || chunk.deltaText != null || chunk.done) {
          assistant.parts = _parseStreamToParts(rawStreamBuffer, assistant.parts, assistant.createdAt, isStreaming: !chunk.done);
          if (mounted) setState(() {});

          // Debounced background save every 3s as crash safety net
          _debounceSaveTimer?.cancel();
          _debounceSaveTimer = Timer(const Duration(seconds: 3), () {
            chatsNotifier.upsert(c);
          });
        }
        if (chunk.done) {
          if (!completer.isCompleted) completer.complete();
        }
      },
      onError: (e) {
        if (assistant.parts.isEmpty || assistant.parts.last is! TextPart) {
          assistant.parts.add(TextPart(''));
        }
        (assistant.parts.last as TextPart).text += '\n[error: $e]';
        if (!completer.isCompleted) completer.complete();
      },
      onDone: () {
        if (!completer.isCompleted) completer.complete();
      },
      cancelOnError: true,
    );

    try {
      await completer.future;
    } catch (_) {}

    _debounceSaveTimer?.cancel();
    if (_activeSubscription != null) {
      await _activeSubscription!.cancel();
      _activeSubscription = null;
    }

    // Calculate cost for this assistant message based on inputs and outputs
    final assistantIndex = c.messages.indexOf(assistant);
    if (assistantIndex != -1) {
      final inputMsgText = c.messages.sublist(0, assistantIndex).map((m) => m.content).join('\n');
      final outputMsgText = assistant.content;
      final inputTokens = TokenCounter.countTokens(inputMsgText);
      final outputTokens = TokenCounter.countTokens(outputMsgText);
      final cost = TokenCounter.estimateCost(c.modelId, inputTokens, outputTokens);
      assistant.cost = cost;
    }

    if (mounted) setState(() => _streaming = false);
    await chatsNotifier.upsert(c);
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

  List<MessagePart> _parseStreamToParts(String raw, List<MessagePart> oldParts, DateTime startTime, {bool isStreaming = false}) {
    final parts = <MessagePart>[];
    final oldThinking = oldParts.whereType<ThinkingPart>().toList();
    int tIndex = 0;
    
    // Matches <think>, <thinking>, <thought>, <reasoning> blocks.
    final regex = RegExp(r'<(think|thinking|thought|reasoning)>(.*?)(</\1>|$)', dotAll: true, caseSensitive: false);
    
    int lastMatchEnd = 0;
    for (final match in regex.allMatches(raw)) {
      if (match.start > lastMatchEnd) {
        final text = raw.substring(lastMatchEnd, match.start);
        if (text.isNotEmpty) parts.add(TextPart(text));
      }
      
      final tag = match.group(1) ?? 'think';
      final content = match.group(2) ?? '';
      final isClosed = match.group(3)?.toLowerCase() == '</${tag.toLowerCase()}>';
      final isThinking = isStreaming ? !isClosed : false;
      
      int duration = 0;
      if (tIndex < oldThinking.length) {
        final oldT = oldThinking[tIndex];
        if (oldT.isThinking && !isThinking) {
          duration = DateTime.now().difference(startTime).inMilliseconds;
        } else if (oldT.isThinking) {
          duration = DateTime.now().difference(startTime).inMilliseconds;
        } else {
          duration = oldT.durationMs;
        }
        tIndex++;
      } else {
        if (isThinking || isStreaming) {
          duration = DateTime.now().difference(startTime).inMilliseconds;
        }
      }
      
      parts.add(ThinkingPart(content.trim(), isThinking, durationMs: duration));
      lastMatchEnd = match.end;
    }
    
    if (lastMatchEnd < raw.length) {
      final text = raw.substring(lastMatchEnd);
      if (text.isNotEmpty || parts.isEmpty) parts.add(TextPart(text));
    }
    
    if (parts.isEmpty) parts.add(TextPart(''));
    return parts;
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(keysProvider);
    final settings = ref.watch(settingsProvider).asData?.value;
    final c = _watchChat();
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
                              return _bubble(history[history.length - 1 - i], hPadding: 16, index: history.length - 1 - i);
                            },
                            childCount: history.length + 1,
                          ),
                        ),
                        // The anchor message and everything after it.
                        SliverList(
                          key: const ValueKey('active-area'),
                          delegate: SliverChildBuilderDelegate(
                            (ctx, i) => _bubble(active[i], isLast: i == active.length - 1, hPadding: 16, index: effectiveAnchorIdx + i),
                            childCount: active.length,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Composer(
                    controller: _composer,
                    onSend: _send,
                    modelId: c.modelId,
                    isStreaming: _streaming,
                    onStop: _stopStreaming,
                    onModelSelected: (AiModel m) async {
                      c.modelId = m.id;
                      await ref.read(chatsProvider.notifier).upsert(c);
                      if (settings != null) {
                        final s = settings.copyWith(defaultModelId: m.id);
                        await ref.read(settingsProvider.notifier).save(s);
                      }
                    },
                  ),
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
    final totalCost = chat.messages.fold<double>(0.0, (sum, m) => sum + (m.cost ?? 0.0));

    return SizedBox(
      height: 60,
      child: Row(
        children: [
          Builder(builder: (c) => IconButton(
            icon: Icon(Icons.menu, size: 26, color: context.appColors.textPrimary),
            onPressed: () => Scaffold.of(c).openDrawer(),
          )),
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(chat.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.medium(size: 16, color: context.appColors.textPrimary)),
                  if (totalCost > 0) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Total: ~\$${totalCost.toStringAsFixed(4)}',
                      style: AppText.body(size: 11, color: context.appColors.textMuted),
                    ),
                  ],
                ],
              ),
            ),
          ),
          IconButton(
              icon: Icon(Icons.chat_bubble_outline, size: 24, color: context.appColors.textPrimary),
              onPressed: () => context.go('/home')),
          IconButton(
              icon: Icon(Icons.settings_outlined, size: 24, color: context.appColors.textPrimary),
              onPressed: () => context.push('/settings')),
        ],
      ),
    );
  }

  Widget _bubble(Message m, {bool isLast = false, double hPadding = 0, int? index}) {
    if (m.role == MessageRole.error) return Padding(padding: EdgeInsets.symmetric(horizontal: hPadding), child: _errorBubble(m));
    final isUser = m.role == MessageRole.user;
    final isLandscape = MediaQuery.orientationOf(context) == Orientation.landscape;
    final c = _chat();
    final branchInfo = (index != null && c != null) ? _getBranchInfo(c, index) : null;

    Widget content;
    if (isUser) {
      content = Align(
        alignment: Alignment.centerRight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onDoubleTap: () => _editMessage(m),
              onLongPress: () => _editMessage(m),
              child: Container(
                margin: const EdgeInsets.only(bottom: 4),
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
                child: _renderParts(m.parts, isUser),
              ),
            ),
            if (c != null && branchInfo != null)
              _buildBranchSelector(c, index!, branchInfo),
            const SizedBox(height: 8),
          ],
        ),
      );
    } else {
      content = Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _renderParts(m.parts, isUser),
            if (_streaming && isLast) ...[
              const SizedBox(height: 8),
              const BlinkingCursor(),
            ],
            if (m.cost != null && m.cost! > 0) ...[
              const SizedBox(height: 4),
              Text(
                '~\$${m.cost!.toStringAsFixed(4)}',
                style: AppText.body(size: 11, color: context.appColors.textMuted),
              ),
            ],
            if (c != null && branchInfo != null)
              _buildBranchSelector(c, index!, branchInfo),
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

  Widget _renderParts(List<MessagePart> parts, bool isUser) {
    if (parts.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: parts.map((p) {
        if (p is TextPart) {
          if (p.text.isEmpty) return const SizedBox.shrink();
          return MarkdownRenderer(text: p.text, isUser: isUser);
        } else if (p is ThinkingPart) {
          return ThinkingWidget(thought: p.thought, isThinking: p.isThinking, isUser: isUser);
        } else if (p is ImagePart) {
          return ImageAttachmentWidget(uri: p.uri, isUser: isUser);
        } else if (p is FilePart) {
          return FileAttachmentWidget(name: p.name, uri: p.uri, sizeBytes: p.sizeBytes, isUser: isUser);
        }
        return const SizedBox.shrink();
      }).toList(),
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
                  onTap: () {
                    final chat = _chat();
                    showModelPickerSheet(
                      context,
                      selectedModelId: chat?.modelId,
                      onModelSelected: (AiModel m) async {
                        if (chat != null) {
                          chat.modelId = m.id;
                          await ref.read(chatsProvider.notifier).upsert(chat);
                          _streamReply();
                        }
                      },
                    );
                  },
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

  BranchInfo? _getBranchInfo(Chat c, int index) {
    if (c.branches.length <= 1) return null;
    final active = c.messages;
    if (index >= active.length) return null;

    final prefixIds = active.sublist(0, index).map((m) => m.id).toList();

    final matchingBranchIndices = <int>[];
    for (int b = 0; b < c.branches.length; b++) {
      final branch = c.branches[b];
      if (branch.length > index) {
        bool match = true;
        for (int k = 0; k < index; k++) {
          if (branch[k].id != prefixIds[k]) {
            match = false;
            break;
          }
        }
        if (match) {
          matchingBranchIndices.add(b);
        }
      }
    }

    if (matchingBranchIndices.length <= 1) return null;

    final uniqueMessageIds = matchingBranchIndices.map((b) => c.branches[b][index].id).toSet();
    if (uniqueMessageIds.length <= 1) {
      return null;
    }

    final currentMatchIndex = matchingBranchIndices.indexOf(c.activeBranchIndex);
    if (currentMatchIndex == -1) return null;

    return BranchInfo(
      currentIndex: currentMatchIndex,
      totalCount: matchingBranchIndices.length,
      branchIndices: matchingBranchIndices,
    );
  }

  Widget _buildBranchSelector(Chat c, int index, BranchInfo info) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, top: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: Icon(Icons.chevron_left, size: 16, color: context.appColors.textMuted),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onPressed: info.currentIndex > 0
                ? () async {
                    c.activeBranchIndex = info.branchIndices[info.currentIndex - 1];
                    await ref.read(chatsProvider.notifier).upsert(c);
                    setState(() {});
                  }
                : null,
          ),
          const SizedBox(width: 4),
          Text(
            '${info.currentIndex + 1} / ${info.totalCount}',
            style: AppText.medium(size: 11, color: context.appColors.textMuted),
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: Icon(Icons.chevron_right, size: 16, color: context.appColors.textMuted),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onPressed: info.currentIndex < info.totalCount - 1
                ? () async {
                    c.activeBranchIndex = info.branchIndices[info.currentIndex + 1];
                    await ref.read(chatsProvider.notifier).upsert(c);
                    setState(() {});
                  }
                : null,
          ),
        ],
      ),
    );
  }

  void _editMessage(Message m) {
    final c = _chat();
    if (c == null || _streaming) return;
    
    final active = c.messages;
    final index = active.indexOf(m);
    if (index == -1) return;

    if (m.role != MessageRole.user) return;

    final text = m.parts.whereType<TextPart>().map((p) => p.text).join('\n');
    final controller = TextEditingController(text: text);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit Message', style: AppText.bold(size: 18)),
        content: TextField(
          controller: controller,
          maxLines: 5,
          minLines: 1,
          style: AppText.body(size: 16),
          decoration: InputDecoration(
            hintText: 'Edit your prompt...',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: AppText.medium(size: 14, color: context.appColors.textMuted)),
          ),
          TextButton(
            onPressed: () async {
              final newText = controller.text.trim();
              Navigator.pop(context);
              if (newText.isEmpty || newText == text) return;

              final prefix = active.sublist(0, index).map((msg) => Message(
                id: msg.id,
                role: msg.role,
                parts: List<MessagePart>.from(msg.parts),
                createdAt: msg.createdAt,
              )).toList();

              final editedMsg = Message(
                id: const Uuid().v4(),
                role: MessageRole.user,
                parts: [TextPart(newText)],
              );
              prefix.add(editedMsg);

              c.branches.add(prefix);
              c.activeBranchIndex = c.branches.length - 1;

              await ref.read(chatsProvider.notifier).upsert(c);
              if (mounted) setState(() {});

              await _streamReply();
            },
            child: Text('Submit', style: AppText.bold(size: 14, color: context.appColors.accent)),
          ),
        ],
      ),
    );
  }
}

class BranchInfo {
  final int currentIndex;
  final int totalCount;
  final List<int> branchIndices;
  BranchInfo({required this.currentIndex, required this.totalCount, required this.branchIndices});
}
