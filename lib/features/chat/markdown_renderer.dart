import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:flutter_highlighter/flutter_highlighter.dart';
import 'package:flutter_highlighter/themes/darcula.dart';
import 'package:flutter_highlighter/themes/github.dart';
import '../../core/tokens.dart';
import 'markdown_extensions.dart';

class MarkdownRenderer extends StatelessWidget {
  final String text;
  final bool isUser;

  const MarkdownRenderer({
    super.key,
    required this.text,
    required this.isUser,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = isUser ? Colors.white : context.appColors.textPrimary;
    return _CustomMarkdownBody(
      data: text,
      styleSheet: _buildStyleSheet(context),
      onTapLink: (text, href, title) {
        if (href != null && href.isNotEmpty) {
          _launchUrl(href);
        }
      },
      extensionSet: md.ExtensionSet.gitHubFlavored,
      inlineSyntaxes: [
        LatexInlineSyntax(),
        CitationSyntax(),
        FileLinkSyntax(),
      ],
      blockSyntaxes: [
        LatexBlockSyntax(),
        CalloutSyntax(),
        MermaidSyntax(),
      ],
      builders: {
        'a': _LinkBuilder(textColor),
        'latex': LatexElementBuilder(textColor),
        'citation': CitationElementBuilder(context.appColors.accent),
        'filelink': FileLinkElementBuilder(textColor, context.appColors.accent),
        'callout': CalloutElementBuilder(),
        'mermaid': MermaidElementBuilder(),
        'code': CodeElementBuilder(),
      },
    );
  }

  MarkdownStyleSheet _buildStyleSheet(BuildContext context) {
    final accentColor = context.appColors.accent;
    final textColor = isUser ? Colors.white : context.appColors.textPrimary;
    final mutedColor = isUser ? Colors.white70 : context.appColors.textMuted;

    return MarkdownStyleSheet(
      h1: AppText.body(size: 28, color: textColor, w: FontWeight.w700, h: 1.3),
      h2: AppText.body(size: 24, color: textColor, w: FontWeight.w700, h: 1.3),
      h3: AppText.body(size: 20, color: textColor, w: FontWeight.w700, h: 1.3),
      h4: AppText.body(size: 18, color: textColor, w: FontWeight.w600, h: 1.3),
      h5: AppText.body(size: 16, color: textColor, w: FontWeight.w600, h: 1.3),
      h6: AppText.body(size: 15, color: textColor, w: FontWeight.w600, h: 1.3),
      p: AppText.body(size: 15, color: textColor, h: 1.5),
      em: AppText.body(size: 15, color: textColor, h: 1.5)
          .copyWith(fontStyle: FontStyle.italic),
      strong: AppText.body(size: 15, color: textColor, w: FontWeight.w600, h: 1.5),
      del: AppText.body(size: 15, color: textColor, h: 1.5)
          .copyWith(decoration: TextDecoration.lineThrough),
      code: AppText.mono(size: 13, color: textColor).copyWith(backgroundColor: Colors.transparent),
      codeblockDecoration: const BoxDecoration(
        color: Colors.transparent,
      ),
      codeblockPadding: const EdgeInsets.symmetric(vertical: 8),
      listBullet: AppText.body(size: 15, color: textColor),
      listIndent: 16,
      blockquote: AppText.body(size: 14, color: mutedColor, h: 1.4),
      blockquoteDecoration: BoxDecoration(
        color: isUser
            ? Colors.white.withAlpha(15)
            : context.appColors.surface.withAlpha(80),
        border: Border(
          left: BorderSide(color: accentColor.withAlpha(150), width: 3),
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      blockquotePadding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      a: AppText.body(size: 15, color: accentColor, h: 1.5)
          .copyWith(decoration: TextDecoration.underline),
      tableBody: AppText.body(size: 13, color: textColor),
      tableHead: AppText.medium(size: 13, color: textColor),
      img: AppText.body(size: 14, color: mutedColor),
    );
  }

  Future<void> _launchUrl(String url) async {
    try {
      debugPrint('Tapped link: $url');
    } catch (e) {
      debugPrint('Could not launch $url: $e');
    }
  }
}

class _LinkBuilder extends MarkdownElementBuilder {
  final Color textColor;
  _LinkBuilder(this.textColor);

  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    final label = element.textContent;
    final href = element.attributes['href'];
    final style = (preferredStyle ?? const TextStyle()).copyWith(
      color: textColor,
      decoration: TextDecoration.underline,
      decorationColor: textColor,
    );
    final recognizer = TapGestureRecognizer()
      ..onTap = () {
        if (href != null && href.isNotEmpty) {
          debugPrint('Tapped link: $href');
        }
      };
    return Text.rich(
      TextSpan(
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.only(right: 3),
              child: Icon(Icons.link, size: 15, color: textColor),
            ),
          ),
          TextSpan(text: label, style: style, recognizer: recognizer),
        ],
      ),
    );
  }
}

class _CustomMarkdownBody extends MarkdownBody {
  const _CustomMarkdownBody({
    required super.data,
    required super.styleSheet,
    required super.onTapLink,
    required super.extensionSet,
    super.builders,
    super.inlineSyntaxes,
    super.blockSyntaxes,
  });
}

class CodeElementBuilder extends MarkdownElementBuilder {
  @override
  Widget? visitElementAfterWithContext(BuildContext context, md.Element element, TextStyle? preferredStyle, TextStyle? parentStyle) {
    if (!element.textContent.contains('\n')) {
      return null;
    }
    var language = 'text';
    if (element.attributes['class'] != null) {
      String lg = element.attributes['class'] as String;
      if (lg.startsWith('language-')) {
        language = lg.substring(9);
      }
    }
    return CodeBlockWidget(code: element.textContent, language: language);
  }
}

class CodeBlockWidget extends StatefulWidget {
  final String code;
  final String language;

  const CodeBlockWidget({super.key, required this.code, required this.language});

  @override
  State<CodeBlockWidget> createState() => _CodeBlockWidgetState();
}

class _CodeBlockWidgetState extends State<CodeBlockWidget> {
  bool _copied = false;
  bool _isCollapsed = false;

  void _copyCode() {
    if (widget.code.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: widget.code));
      setState(() => _copied = true);
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) setState(() => _copied = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final codeTheme = Theme.of(context).brightness == Brightness.dark ? darculaTheme : githubTheme;
    
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      constraints: const BoxConstraints(minWidth: 160),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark 
            ? const Color(0xFF2B2B2B) 
            : const Color(0xFFF8F8F8),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.appColors.divider, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            decoration: BoxDecoration(
              color: context.appColors.surface,
              border: Border(
                bottom: BorderSide(
                  color: context.appColors.divider,
                  width: 0.5,
                ),
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    widget.language.isNotEmpty ? widget.language : 'Code',
                    style: AppText.body(size: 12, color: context.appColors.textMuted),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: _copyCode,
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        child: Text(
                          _copied ? '✓ Copied' : 'Copy',
                          style: AppText.body(
                            size: 11,
                            color: _copied ? Colors.green : context.appColors.accent,
                            w: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    InkWell(
                      onTap: () {
                        setState(() {
                          _isCollapsed = !_isCollapsed;
                        });
                      },
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          _isCollapsed ? Icons.expand_more : Icons.expand_less,
                          size: 16,
                          color: context.appColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Code Content
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity, height: 0),
            secondChild: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: HighlightView(
                  widget.code,
                  language: widget.language,
                  theme: codeTheme,
                  padding: EdgeInsets.zero,
                  textStyle: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13,
                  ),
                ),
              ),
            ),
            crossFadeState: _isCollapsed ? CrossFadeState.showFirst : CrossFadeState.showSecond,
            duration: const Duration(milliseconds: 200),
          ),
        ],
      ),
    );
  }
}
