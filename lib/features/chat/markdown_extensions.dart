import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:go_router/go_router.dart';
import '../../core/tokens.dart';

// --- MATH (LATEX) ---
class LatexInlineSyntax extends md.InlineSyntax {
  LatexInlineSyntax() : super(r'\$\$([\s\S]*?)\$\$|\$([^\$]*?)\$|\\\[([\s\S]*?)\\\]|\\\(([\s\S]*?)\\\)');

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    final mathContent = match[1] ?? match[2] ?? match[3] ?? match[4] ?? '';
    final isBlock = match[1] != null || match[3] != null;
    
    final element = md.Element.text('latex', mathContent);
    element.attributes['isBlock'] = isBlock.toString();
    parser.addNode(element);
    return true;
  }
}

class LatexBlockSyntax extends md.BlockSyntax {
  @override
  RegExp get pattern => RegExp(r'^\s*(\$\$|\\\[|\\begin\{[a-zA-Z0-9*]+\})(.*)$');

  @override
  md.Node? parse(md.BlockParser parser) {
    final match = pattern.firstMatch(parser.current.content);
    if (match == null) return null;

    final openMarker = match[1] ?? ''; 
    String closeMarker;
    if (openMarker == r'$$') {
      closeMarker = r'$$';
    } else if (openMarker == r'\[') {
      closeMarker = r'\]';
    } else if (openMarker.length >= 7) {
      final env = openMarker.substring(7, openMarker.length - 1); 
      closeMarker = '\\end{$env}';
    } else {
      closeMarker = '';
    }
    
    final lines = <String>[];
    final restOfLine = match[2] ?? '';
    
    if (openMarker.startsWith(r'\begin')) {
      lines.add(openMarker + restOfLine);
    } else {
      lines.add(restOfLine);
    }

    if (!openMarker.startsWith(r'\begin') && restOfLine.contains(closeMarker)) {
       final content = restOfLine.substring(0, restOfLine.indexOf(closeMarker));
       parser.advance();
       final element = md.Element.text('latex', content);
       element.attributes['isBlock'] = 'true';
       return md.Element('p', [element]);
    } else if (openMarker.startsWith(r'\begin') && restOfLine.contains(closeMarker)) {
       parser.advance();
       final element = md.Element.text('latex', lines[0]);
       element.attributes['isBlock'] = 'true';
       return md.Element('p', [element]);
    }
    
    parser.advance();

    while (!parser.isDone) {
      final line = parser.current.content;
      if (line.contains(closeMarker)) {
        if (openMarker.startsWith(r'\begin')) {
           lines.add(line); 
        } else {
           lines.add(line.substring(0, line.indexOf(closeMarker)));
        }
        parser.advance();
        break;
      }
      lines.add(line);
      parser.advance();
    }
    
    final element = md.Element.text('latex', lines.join('\n'));
    element.attributes['isBlock'] = 'true';
    return md.Element('p', [element]);
  }
}

class LatexElementBuilder extends MarkdownElementBuilder {
  final Color textColor;
  LatexElementBuilder(this.textColor);

  @override
  Widget visitElementAfterWithContext(BuildContext context, md.Element element, TextStyle? preferredStyle, TextStyle? parentStyle) {
    final mathContent = element.textContent;
    final isBlock = element.attributes['isBlock'] == 'true';
    
    return Container(
      margin: isBlock ? const EdgeInsets.symmetric(vertical: 8.0) : EdgeInsets.zero,
      child: Math.tex(
        mathContent,
        textStyle: TextStyle(color: textColor, fontSize: isBlock ? 16 : 14),
        mathStyle: isBlock ? MathStyle.display : MathStyle.text,
      ),
    );
  }
}

// --- CITATIONS ---
class CitationSyntax extends md.InlineSyntax {
  CitationSyntax() : super(r'\[\^(\d+|[a-zA-Z0-9_-]+)\]');

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    final citationId = match[1] ?? '';
    final element = md.Element.text('citation', citationId);
    parser.addNode(element);
    return true;
  }
}

class CitationElementBuilder extends MarkdownElementBuilder {
  final Color accentColor;
  CitationElementBuilder(this.accentColor);

  @override
  Widget visitElementAfterWithContext(BuildContext context, md.Element element, TextStyle? preferredStyle, TextStyle? parentStyle) {
    final citationId = element.textContent;
    
    return GestureDetector(
      onTap: () {
        _showCitationDialog(context, citationId);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: accentColor.withAlpha(30),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: accentColor.withAlpha(100), width: 0.5),
        ),
        child: Text(
          '^$citationId',
          style: TextStyle(color: accentColor, fontSize: 11, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  void _showCitationDialog(BuildContext context, String citationId) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: context.appColors.surface,
          title: Text('Citation [$citationId]', style: TextStyle(color: context.appColors.textPrimary)),
          content: Text(
            'Information for citation $citationId', // Ideally, fetch the citation content from the markdown document
            style: TextStyle(color: context.appColors.textPrimary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }
}

// --- FILE LINKS ---
class FileLinkSyntax extends md.InlineSyntax {
  // Matches [label](file://path) or [label](path/to/file.ext) if it looks like a file path
  // Since flutter_markdown handles links already, we can either override the link builder
  // or add a specific syntax. Let's add a specific syntax for `[label](file://...)`.
  FileLinkSyntax() : super(r'\[([^\]]+)\]\((file:\/\/[^\)]+)\)');

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    final label = match[1] ?? 'File';
    final path = match[2] ?? '';
    final element = md.Element.text('filelink', label);
    element.attributes['path'] = path;
    parser.addNode(element);
    return true;
  }
}

class FileLinkElementBuilder extends MarkdownElementBuilder {
  final Color textColor;
  final Color accentColor;

  FileLinkElementBuilder(this.textColor, this.accentColor);

  @override
  Widget visitElementAfterWithContext(BuildContext context, md.Element element, TextStyle? preferredStyle, TextStyle? parentStyle) {
    final label = element.textContent;
    final path = element.attributes['path'] ?? '';

    return GestureDetector(
      onTap: () {
        debugPrint('Opening file: $path');
        // Handle file open logic here
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: context.appColors.surface,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: context.appColors.divider),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.insert_drive_file_outlined, size: 14, color: accentColor),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(color: textColor, fontSize: 13, decoration: TextDecoration.underline),
            ),
          ],
        ),
      ),
    );
  }
}

// --- CALLOUTS (COLLAPSING TAGS / ALERTS) ---
class CalloutSyntax extends md.BlockSyntax {
  // Matches > [!NOTE], > [!WARNING], etc.
  @override
  RegExp get pattern => RegExp(r'^>\s*\[!([A-Z]+)\]\s*(.*)$');

  @override
  md.Node? parse(md.BlockParser parser) {
    final match = pattern.firstMatch(parser.current.content);
    if (match == null) return null;

    final type = match[1] ?? 'NOTE';
    final firstLineContent = match[2] ?? '';
    
    // We need to consume lines as long as they start with >
    final lines = <String>[firstLineContent];
    parser.advance();

    while (!parser.isDone) {
      final line = parser.current.content;
      if (line.startsWith('>')) {
        lines.add(line.replaceFirst(RegExp(r'^>\s?'), ''));
        parser.advance();
      } else {
        break;
      }
    }

    final element = md.Element('callout', [md.Text(lines.join('\n'))]);
    element.attributes['type'] = type.toLowerCase();
    return md.Element('p', [element]);
  }
}

class CalloutElementBuilder extends MarkdownElementBuilder {
  @override
  Widget visitElementAfterWithContext(BuildContext context, md.Element element, TextStyle? preferredStyle, TextStyle? parentStyle) {
    final type = element.attributes['type'] ?? 'note';
    final content = element.textContent;

    Color color;
    IconData icon;
    String title;

    switch (type) {
      case 'warning':
        color = Colors.orange;
        icon = Icons.warning_amber_rounded;
        title = 'Warning';
        break;
      case 'important':
        color = Colors.purpleAccent;
        icon = Icons.info_outline;
        title = 'Important';
        break;
      case 'tip':
        color = Colors.green;
        icon = Icons.lightbulb_outline;
        title = 'Tip';
        break;
      case 'caution':
        color = Colors.red;
        icon = Icons.dangerous_outlined;
        title = 'Caution';
        break;
      case 'note':
      default:
        color = Colors.blue;
        icon = Icons.info_outline;
        title = 'Note';
        break;
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        border: Border(left: BorderSide(color: color, width: 4)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: ExpansionTile(
        initiallyExpanded: true,
        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        shape: const Border(),
        collapsedShape: const Border(),
        leading: Icon(icon, color: color, size: 20),
        title: Text(
          title,
          style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14),
        ),
        children: [
          // Parse the inner markdown
          MarkdownBody(
            data: content,
            styleSheet: MarkdownStyleSheet(
              p: TextStyle(color: context.appColors.textPrimary, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

// --- MERMAID ---
class MermaidSyntax extends md.BlockSyntax {
  @override
  RegExp get pattern => RegExp(r'^```mermaid\s*$');

  @override
  md.Node? parse(md.BlockParser parser) {
    parser.advance();
    final lines = <String>[];
    
    while (!parser.isDone) {
      final line = parser.current.content;
      if (line.trim() == '```') {
        parser.advance();
        break;
      }
      lines.add(line);
      parser.advance();
    }
    
    final element = md.Element.text('mermaid', lines.join('\n'));
    return md.Element('p', [element]);
  }
}

class MermaidElementBuilder extends MarkdownElementBuilder {
  @override
  Widget visitElementAfterWithContext(BuildContext context, md.Element element, TextStyle? preferredStyle, TextStyle? parentStyle) {
    final mermaidCode = element.textContent;
    return MermaidWidget(code: mermaidCode);
  }
}

class MermaidWidget extends StatefulWidget {
  final String code;
  const MermaidWidget({super.key, required this.code});

  @override
  State<MermaidWidget> createState() => _MermaidWidgetState();
}

class _MermaidWidgetState extends State<MermaidWidget> {
  WebViewController? _controller;
  bool _isLoading = true;
  bool _isRendered = false;
  static String? _mermaidJsContent;

  @override
  void didUpdateWidget(MermaidWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.code != widget.code && _isRendered) {
      _loadMermaid();
    }
  }

  void _initWebView() {
    _isLoading = true;
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (String url) {
            if (mounted) {
              setState(() {
                _isLoading = false;
              });
            }
          },
        ),
      );
      
    _loadMermaid();
  }

  Future<void> _loadMermaid() async {
    if (_controller == null) return;
    
    if (_mermaidJsContent == null) {
      try {
        _mermaidJsContent = await rootBundle.loadString('assets/mermaid.min.js');
      } catch (e) {
        debugPrint('Error loading local mermaid library: $e');
      }
    }

    final scriptTag = _mermaidJsContent != null
        ? '<script>$_mermaidJsContent</script>'
        : '<script src="https://cdn.jsdelivr.net/npm/mermaid@10/dist/mermaid.min.js"></script>';

    final htmlContent = '''
    <!DOCTYPE html>
    <html>
      <head>
        <meta name="viewport" content="width=device-width, initial-scale=1">
        $scriptTag
        <script>
          mermaid.initialize({ startOnLoad: true, theme: 'dark' });
        </script>
        <style>
          body { 
            margin: 0; 
            padding: 16px; 
            background-color: transparent; 
            display: flex; 
            justify-content: center; 
          }
        </style>
      </head>
      <body>
        <div class="mermaid">
          ${widget.code}
        </div>
      </body>
    </html>
    ''';

    _controller!.loadHtmlString(htmlContent);
  }

  @override
  Widget build(BuildContext context) {
    final accentColor = context.appColors.accent;

    if (!_isRendered) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        height: 140,
        width: double.infinity,
        decoration: BoxDecoration(
          color: context.appColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.appColors.divider, width: 0.5),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              setState(() {
                _isRendered = true;
              });
              _initWebView();
            },
            borderRadius: BorderRadius.circular(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: accentColor.withAlpha(20),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.schema_outlined,
                    color: accentColor,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Mermaid Flowchart / Diagram',
                  style: AppText.medium(size: 13, color: context.appColors.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tap to render diagram offline',
                  style: AppText.body(size: 11, color: context.appColors.textMuted),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      height: 340,
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.appColors.divider, width: 0.5),
      ),
      child: Column(
        children: [
          // Elegant Header
          Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: context.appColors.surface,
              border: Border(
                bottom: BorderSide(
                  color: context.appColors.divider,
                  width: 0.5,
                ),
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.schema_outlined, size: 16, color: accentColor),
                    const SizedBox(width: 6),
                    Text(
                      'Mermaid Diagram',
                      style: AppText.medium(size: 12, color: context.appColors.textPrimary),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Open in full-screen view
                    InkWell(
                      onTap: () => context.push('/mermaid-view', extra: widget.code),
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.open_in_full_rounded, size: 13, color: accentColor),
                            const SizedBox(width: 4),
                            Text(
                              'Open',
                              style: AppText.body(size: 11, color: accentColor),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    // Collapse
                    InkWell(
                      onTap: () {
                        setState(() {
                          _isRendered = false;
                          _controller = null; // Release WebView resources
                        });
                      },
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.unfold_less, size: 14, color: context.appColors.textMuted),
                            const SizedBox(width: 4),
                            Text(
                              'Collapse',
                              style: AppText.body(size: 11, color: context.appColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // WebView content
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(12),
                bottomRight: Radius.circular(12),
              ),
              child: Stack(
                children: [
                  if (_controller != null)
                    WebViewWidget(controller: _controller!),
                  if (_isLoading)
                    const Center(child: CircularProgressIndicator()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
