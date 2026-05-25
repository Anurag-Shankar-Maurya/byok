import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/tokens.dart';

void openImagePreview(BuildContext context, {required String uri}) {
  Navigator.push(
    context,
    PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.black.withValues(alpha: 0.9),
      pageBuilder: (context, animation, secondaryAnimation) => ImagePreviewPage(uri: uri),
      transitionsBuilder: (context, animation, _, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    ),
  );
}

class ImagePreviewPage extends StatefulWidget {
  final String uri;
  const ImagePreviewPage({super.key, required this.uri});

  @override
  State<ImagePreviewPage> createState() => _ImagePreviewPageState();
}

class _ImagePreviewPageState extends State<ImagePreviewPage> {
  final TransformationController _transformationCtrl = TransformationController();
  TapDownDetails? _doubleTapDetails;
  bool _isSaving = false;

  @override
  void dispose() {
    _transformationCtrl.dispose();
    super.dispose();
  }

  void _handleDoubleTap() {
    if (_transformationCtrl.value != Matrix4.identity()) {
      _transformationCtrl.value = Matrix4.identity();
    } else {
      final position = _doubleTapDetails!.localPosition;
      _transformationCtrl.value = Matrix4.translationValues(-position.dx * 1.5, -position.dy * 1.5, 0.0)
        * Matrix4.diagonal3Values(2.5, 2.5, 1.0);
    }
  }

  Future<void> _downloadAndSaveImage() async {
    setState(() => _isSaving = true);
    try {
      final bytes = _getImageBytes(widget.uri);
      if (bytes == null) {
        throw Exception('Unsupported image format');
      }

      // 1. Get standard directory
      Directory? baseDir;
      if (Platform.isAndroid) {
        baseDir = await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
      } else {
        baseDir = await getApplicationDocumentsDirectory();
      }

      // Save file name with timestamp
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'byok_image_$timestamp.jpg';
      final savePath = '${baseDir.path}/$fileName';
      
      final file = File(savePath);
      await file.writeAsBytes(bytes);

      if (!mounted) return;

      // 2. Invoke native share sheet so user can "Save Image" to Photos Gallery
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(savePath, mimeType: 'image/jpeg')],
          subject: 'Downloaded Image',
        ),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved file to local storage!'),
            backgroundColor: context.appColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save image: $e'),
            backgroundColor: context.appColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  List<int>? _getImageBytes(String uri) {
    try {
      if (uri.startsWith('data:image/') && uri.contains('base64,')) {
        final base64Data = uri.split('base64,').last;
        return base64Decode(base64Data);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    ImageProvider provider;
    if (widget.uri.startsWith('http')) {
      provider = NetworkImage(widget.uri);
    } else if (widget.uri.startsWith('file://')) {
      provider = FileImage(File(widget.uri.replaceFirst('file://', '')));
    } else if (widget.uri.startsWith('data:image/') && widget.uri.contains('base64,')) {
      final base64Data = widget.uri.split('base64,').last;
      provider = MemoryImage(base64Decode(base64Data));
    } else {
      provider = const AssetImage('assets/byoklogo.png');
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.4),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.download_rounded, color: Colors.white, size: 24),
              tooltip: 'Download & Share',
              onPressed: _downloadAndSaveImage,
            ),
        ],
      ),
      body: Center(
        child: Hero(
          tag: widget.uri,
          child: GestureDetector(
            onDoubleTapDown: (details) => _doubleTapDetails = details,
            onDoubleTap: _handleDoubleTap,
            child: InteractiveViewer(
              transformationController: _transformationCtrl,
              panEnabled: true,
              scaleEnabled: true,
              minScale: 0.5,
              maxScale: 4.0,
              child: Image(
                image: provider,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
