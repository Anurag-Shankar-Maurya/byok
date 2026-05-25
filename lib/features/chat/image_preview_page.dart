import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'attachment_widgets.dart';
import '../../core/tokens.dart';

void openImagePreview(BuildContext context, {required String uri}) {
  Navigator.push(
    context,
    PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.black.withValues(alpha: 0.85),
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

  Future<void> _handleDownload() async {
    setState(() => _isSaving = true);
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    await downloadAttachment(
      context,
      name: 'byok_image_$timestamp.jpg',
      uri: widget.uri,
    );
    if (mounted) {
      setState(() => _isSaving = false);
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
      backgroundColor: Colors.black.withValues(alpha: 0.85),
      body: Stack(
        children: [
          // Full-screen Image Interactive Viewer
          Positioned.fill(
            child: Center(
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
          ),

          // Floating Glassmorphic App Bar
          Positioned(
            top: MediaQuery.paddingOf(context).top + 12,
            left: 16,
            right: 16,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  color: Colors.white.withValues(alpha: 0.08),
                  child: Row(
                    children: [
                      // Back Arrow Circle Close Trigger
                      InkWell(
                        onTap: () => Navigator.pop(context),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Image Preview',
                          style: AppText.medium(size: 15, color: Colors.white),
                        ),
                      ),
                      // Modern Arrow Down Download Circle
                      if (_isSaving)
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 14),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          ),
                        )
                      else
                        InkWell(
                          onTap: _handleDownload,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.08),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.arrow_downward_rounded, // Modern download arrow down icon
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          
          // Bottom Gestures Guide Capsule
          Positioned(
            bottom: MediaQuery.paddingOf(context).bottom + 20,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 0.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.pinch_outlined, color: Colors.white70, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      'Pinch to zoom · Double tap to scale',
                      style: AppText.body(size: 11, color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
