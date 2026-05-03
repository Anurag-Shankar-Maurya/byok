import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:markdown/markdown.dart' as md;
import '../../core/tokens.dart';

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
    return MarkdownBody(
      data: text,
      styleSheet: _buildStyleSheet(context),
      onTapLink: (text, href, title) {
        if (href != null && href.isNotEmpty) {
          _launchUrl(href);
        }
      },
      extensionSet: md.ExtensionSet.gitHubFlavored,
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
      code: AppText.mono(size: 12, color: AppColors.codeText),
      codeblockDecoration: BoxDecoration(
        color: AppColors.codeBg,
        borderRadius: BorderRadius.circular(8),
      ),
      codeblockPadding: const EdgeInsets.all(12),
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
