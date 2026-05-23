import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/tokens.dart';

class MermaidViewPage extends StatefulWidget {
  final String code;
  const MermaidViewPage({super.key, required this.code});

  @override
  State<MermaidViewPage> createState() => _MermaidViewPageState();
}

class _MermaidViewPageState extends State<MermaidViewPage> {
  late WebViewController _controller;
  bool _isLoading = true;
  bool _isExporting = false;
  static String? _mermaidJsContent;

  @override
  void initState() {
    super.initState();
    _initWebView();
  }

  void _initWebView() {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..addJavaScriptChannel(
        'SvgChannel',
        onMessageReceived: (msg) => _handleSvgExport(msg.message),
      )
      ..addJavaScriptChannel(
        'PngChannel',
        onMessageReceived: (msg) => _handlePngExport(msg.message),
      )
      ..addJavaScriptChannel(
        'ErrorChannel',
        onMessageReceived: (msg) => _showExportError(msg.message),
      )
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

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        _loadContent(isDark);
      }
    });
  }

  Future<void> _loadContent(bool isDark) async {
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

    final bgColor = isDark ? '#121214' : '#f5f5f7';
    final mermaidTheme = isDark ? 'dark' : 'default';

    final htmlContent = '''
<!DOCTYPE html>
<html>
  <head>
    <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=5.0, user-scalable=yes">
    $scriptTag
    <script>
      mermaid.initialize({
        startOnLoad: true,
        theme: '$mermaidTheme',
        securityLevel: 'loose',
        flowchart: { useMaxWidth: false },
        sequence: { useMaxWidth: false },
        gantt: { useMaxWidth: false },
        journey: { useMaxWidth: false },
        class: { useMaxWidth: false },
        state: { useMaxWidth: false },
        er: { useMaxWidth: false }
      });

      function exportSvg() {
        try {
          const svgEl = document.querySelector('svg');
          if (!svgEl) {
            if (typeof ErrorChannel !== 'undefined') ErrorChannel.postMessage('No SVG found. Please wait for the diagram to render.');
            return;
          }
          if (typeof SvgChannel !== 'undefined') {
            SvgChannel.postMessage(svgEl.outerHTML);
          }
        } catch (e) {
          if (typeof ErrorChannel !== 'undefined') ErrorChannel.postMessage(e.message);
        }
      }

      function exportPng() {
        try {
          const svgEl = document.querySelector('svg');
          if (!svgEl) {
            if (typeof ErrorChannel !== 'undefined') ErrorChannel.postMessage('No SVG found. Please wait for the diagram to render.');
            return;
          }

          // Get dimensions accurately
          let width = 800;
          let height = 600;
          
          if (svgEl.viewBox && svgEl.viewBox.baseVal) {
            width = svgEl.viewBox.baseVal.width || width;
            height = svgEl.viewBox.baseVal.height || height;
          }
          
          if (width === 800 || height === 600 || width === 0 || height === 0) {
            try {
              const rect = svgEl.getBoundingClientRect();
              if (rect.width > 0 && rect.height > 0) {
                width = rect.width;
                height = rect.height;
              }
            } catch (e) {}
          }

          const svgData = new XMLSerializer().serializeToString(svgEl);
          const svgBlob = new Blob([svgData], { type: 'image/svg+xml;charset=utf-8' });
          const url = URL.createObjectURL(svgBlob);

          const img = new Image();
          img.onload = function() {
            const scale = 3; // 3x scale for premium print-quality high-res PNG export
            const canvas = document.createElement('canvas');
            canvas.width = width * scale;
            canvas.height = height * scale;
            const ctx = canvas.getContext('2d');
            ctx.scale(scale, scale);
            
            // Fill premium background (light or dark depending on theme)
            ctx.fillStyle = '$bgColor';
            ctx.fillRect(0, 0, width, height);
            
            ctx.drawImage(img, 0, 0, width, height);
            URL.revokeObjectURL(url);
            
            if (typeof PngChannel !== 'undefined') {
              PngChannel.postMessage(canvas.toDataURL('image/png').split(',')[1]);
            }
          };
          img.onerror = function() {
            if (typeof ErrorChannel !== 'undefined') ErrorChannel.postMessage('Failed to convert SVG to image.');
          };
          img.src = url;
        } catch (e) {
          if (typeof ErrorChannel !== 'undefined') ErrorChannel.postMessage(e.message);
        }
      }
    </script>
    <style>
      * { box-sizing: border-box; margin: 0; padding: 0; }
      html, body {
        background-color: $bgColor;
        width: 100%;
        height: 100%;
        overflow: auto;
      }
      body {
        display: flex;
        align-items: center;
        justify-content: center;
        padding: 24px;
        -webkit-text-size-adjust: 100%;
      }
      .mermaid {
        display: block;
        margin: auto;
      }
      .mermaid svg {
        display: block;
        margin: auto;
        max-width: none !important;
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

    _controller.loadHtmlString(htmlContent);
  }

  // ─── Export Handlers ────────────────────────────────────────────────────────

  Future<void> _handleSvgExport(String svgContent) async {
    if (!mounted) return;
    setState(() => _isExporting = false);
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/mermaid_diagram.svg');
      await file.writeAsString(svgContent);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/svg+xml')],
          subject: 'Mermaid Diagram',
        ),
      );
    } catch (e) {
      _showExportError('Failed to export SVG: $e');
    }
  }

  Future<void> _handlePngExport(String base64Png) async {
    if (!mounted) return;
    setState(() => _isExporting = false);
    try {
      final bytes = base64Decode(base64Png);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/mermaid_diagram.png');
      await file.writeAsBytes(bytes);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          subject: 'Mermaid Diagram',
        ),
      );
    } catch (e) {
      _showExportError('Failed to export PNG: $e');
    }
  }

  void _showExportError(String message) {
    if (!mounted) return;
    setState(() => _isExporting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade800,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _triggerExport(String type) {
    setState(() => _isExporting = true);
    if (type == 'svg') {
      _controller.runJavaScript('exportSvg()');
    } else {
      _controller.runJavaScript('exportPng()');
    }
  }

  // ─── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final accentColor = context.appColors.accent;

    return Scaffold(
      backgroundColor: context.appColors.bg,
      appBar: AppBar(
        backgroundColor: context.appColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: context.appColors.textPrimary),
          onPressed: () => context.pop(),
        ),
        title: Row(
          children: [
            Icon(Icons.schema_outlined, size: 18, color: accentColor),
            const SizedBox(width: 8),
            Text(
              'Mermaid Diagram',
              style: AppText.medium(size: 15, color: context.appColors.textPrimary),
            ),
          ],
        ),
        actions: [
          if (_isExporting)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: accentColor,
                ),
              ),
            )
          else ...[
            // SVG Export
            _ExportButton(
              label: 'SVG',
              icon: Icons.code_rounded,
              color: accentColor,
              onTap: !_isLoading ? () => _triggerExport('svg') : null,
            ),
            const SizedBox(width: 4),
            // PNG Export
            _ExportButton(
              label: 'PNG',
              icon: Icons.image_outlined,
              color: accentColor,
              onTap: !_isLoading ? () => _triggerExport('png') : null,
            ),
            const SizedBox(width: 8),
          ],
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Container(height: 0.5, color: context.appColors.divider),
        ),
      ),
      body: Stack(
        children: [
          // Full-screen interactive WebView with native scroll and pinch-zoom
          Positioned.fill(
            child: WebViewWidget(controller: _controller),
          ),
          if (_isLoading)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: accentColor),
                  const SizedBox(height: 16),
                  Text(
                    'Rendering diagram…',
                    style: AppText.body(size: 13, color: context.appColors.textMuted),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ─── Export Button Widget ─────────────────────────────────────────────────────

class _ExportButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _ExportButton({
    required this.label,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDisabled = onTap == null;
    final buttonColor = isDisabled ? context.appColors.textMuted.withAlpha(120) : color;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: buttonColor.withAlpha(isDisabled ? 10 : 20),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: buttonColor.withAlpha(isDisabled ? 30 : 60), width: 0.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: buttonColor),
            const SizedBox(width: 4),
            Text(
              label,
              style: AppText.medium(size: 11, color: buttonColor),
            ),
          ],
        ),
      ),
    );
  }
}
