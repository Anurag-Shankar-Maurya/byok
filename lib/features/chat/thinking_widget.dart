import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/tokens.dart';
import 'markdown_renderer.dart';

class ThinkingWidget extends StatefulWidget {
  final String thought;
  final bool isThinking;
  final bool isUser;
  final int durationMs;

  const ThinkingWidget({
    super.key,
    required this.thought,
    this.isThinking = false,
    required this.isUser,
    this.durationMs = 0,
  });

  @override
  State<ThinkingWidget> createState() => _ThinkingWidgetState();
}

class _ThinkingWidgetState extends State<ThinkingWidget> {
  Timer? _timer;
  final ExpansibleController _controller = ExpansibleController();
  final ScrollController _scrollController = ScrollController();
  int _dotCount = 0;

  @override
  void initState() {
    super.initState();
    if (widget.isThinking) {
      _startTimer();
    }
  }

  @override
  void didUpdateWidget(ThinkingWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isThinking && !widget.isThinking) {
      _timer?.cancel();
      if (_controller.isExpanded) {
        _controller.collapse();
      }
    } else if (!oldWidget.isThinking && widget.isThinking) {
      _startTimer();
    }

    if (widget.isThinking && widget.thought != oldWidget.thought) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
        }
      });
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (t) {
      if (mounted) {
        setState(() {
          _dotCount = (_dotCount + 1) % 4;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  String _formatDuration(int ms) {
    if (ms == 0) return '';
    final s = ms ~/ 1000;
    if (s < 60) return 'Thought for $s seconds';
    final m = s ~/ 60;
    final r = s % 60;
    return r == 0 ? 'Thought for $m minutes' : 'Thought for $m minutes $r seconds';
  }

  @override
  Widget build(BuildContext context) {
    final mutedColor = widget.isUser ? Colors.white70 : context.appColors.textMuted;
    final bgColor = widget.isUser ? Colors.white.withAlpha(20) : context.appColors.surface;

    final durationText = _formatDuration(widget.durationMs);
    final titleText = widget.isThinking 
      ? 'Thinking${'.' * _dotCount}' 
      : durationText.isNotEmpty ? durationText : 'Thought process';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.appColors.divider, width: 0.5),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          controller: _controller,
          initiallyExpanded: widget.isThinking,
          tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          title: Row(
            children: [
              if (widget.isThinking) ...[
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(context.appColors.accent),
                  ),
                ),
                const SizedBox(width: 10),
              ] else ...[
                Icon(Icons.psychology_outlined, size: 18, color: mutedColor),
                const SizedBox(width: 8),
              ],
              Text(
                titleText,
                style: AppText.medium(size: 14, color: mutedColor),
              ),
            ],
          ),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: widget.isThinking
                  ? ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 65),
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        physics: const ClampingScrollPhysics(),
                        child: Text(
                          widget.thought.isEmpty ? '...' : widget.thought,
                          style: AppText.body(size: 14, color: mutedColor).copyWith(fontStyle: FontStyle.italic),
                        ),
                      ),
                    )
                  : Container(
                      padding: const EdgeInsets.only(left: 12),
                      decoration: BoxDecoration(
                        border: Border(
                          left: BorderSide(
                            color: mutedColor.withValues(alpha: 0.3), 
                            width: 2,
                          ),
                        ),
                      ),
                      child: Opacity(
                        opacity: 0.8,
                        child: MarkdownRenderer(
                          text: widget.thought,
                          isUser: widget.isUser,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
