import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/tokens.dart';
import 'image_preview_page.dart';

/// Standard, high-performance attachment downloader sharing routine
Future<void> downloadAttachment(BuildContext context, {required String name, required String uri}) async {
  try {
    List<int>? bytes;
    if (uri.startsWith('data:') && uri.contains('base64,')) {
      final base64Data = uri.split('base64,').last;
      bytes = base64Decode(base64Data);
    } else if (uri.startsWith('file://')) {
      final file = File(uri.replaceFirst('file://', ''));
      if (await file.exists()) {
        bytes = await file.readAsBytes();
      }
    }

    if (bytes == null) {
      throw Exception('Unsupported file format or source');
    }

    // Resolve directory
    Directory? baseDir;
    if (Platform.isAndroid) {
      baseDir = await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
    } else {
      baseDir = await getApplicationDocumentsDirectory();
    }

    final savePath = '${baseDir.path}/$name';
    final file = File(savePath);
    await file.writeAsBytes(bytes);

    // Share natively to allow first-class Photos Gallery saving or AirDrop sharing
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(savePath)],
        subject: name,
      ),
    );

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Successfully downloaded "$name"!'),
          backgroundColor: context.appColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Download failed: $e'),
          backgroundColor: context.appColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}

class ImageAttachmentWidget extends StatelessWidget {
  final String uri;
  final bool isUser;

  const ImageAttachmentWidget({
    super.key,
    required this.uri,
    required this.isUser,
  });

  @override
  Widget build(BuildContext context) {
    Widget imageWidget;
    if (uri.startsWith('http')) {
      imageWidget = Image.network(uri, fit: BoxFit.cover);
    } else if (uri.startsWith('file://')) {
      imageWidget = Image.file(File(uri.replaceFirst('file://', '')), fit: BoxFit.cover);
    } else if (uri.startsWith('data:image/') && uri.contains('base64,')) {
      try {
        final base64Data = uri.split('base64,').last;
        final bytes = base64Decode(base64Data);
        imageWidget = Image.memory(bytes, fit: BoxFit.cover);
      } catch (_) {
        imageWidget = const Center(child: Icon(Icons.broken_image));
      }
    } else {
      imageWidget = const Center(child: Icon(Icons.broken_image));
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8, top: 4),
      constraints: const BoxConstraints(maxHeight: 250),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.appColors.dividerSoft, width: 0.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Image Tap Preview Link
          InkWell(
            onTap: () => openImagePreview(context, uri: uri),
            child: Hero(
              tag: uri,
              child: imageWidget,
            ),
          ),
          
          // Floating Circular Download Button
          Positioned(
            bottom: 10,
            right: 10,
            child: _ModernDownloadButton(
              onTap: () {
                final timestamp = DateTime.now().millisecondsSinceEpoch;
                downloadAttachment(
                  context,
                  name: 'byok_image_$timestamp.jpg',
                  uri: uri,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class FileAttachmentWidget extends StatelessWidget {
  final String name;
  final String uri;
  final int sizeBytes;
  final bool isUser;

  const FileAttachmentWidget({
    super.key,
    required this.name,
    required this.uri,
    required this.sizeBytes,
    required this.isUser,
  });

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1048576) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / 1048576).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = isUser ? Colors.white.withAlpha(20) : context.appColors.surface;
    final textColor = isUser ? Colors.white : context.appColors.textPrimary;
    final mutedColor = isUser ? Colors.white70 : context.appColors.textMuted;

    return Container(
      margin: const EdgeInsets.only(bottom: 8, top: 4),
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.appColors.dividerSoft, width: 0.5),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () {
                debugPrint('Tapped file $uri');
              },
              child: Row(
                children: [
                  Icon(Icons.insert_drive_file_outlined, color: context.appColors.accent, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name.isNotEmpty ? name : 'Unknown File',
                          style: AppText.medium(size: 14, color: textColor),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatBytes(sizeBytes),
                          style: AppText.body(size: 11, color: mutedColor),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Clean Download Button
          _ModernDownloadButton(
            onTap: () => downloadAttachment(context, name: name, uri: uri),
          ),
        ],
      ),
    );
  }
}

class _ModernDownloadButton extends StatelessWidget {
  final VoidCallback onTap;
  const _ModernDownloadButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          child: const Icon(
            Icons.arrow_downward_rounded, // Modern arrow downward download icon
            color: Colors.white,
            size: 20,
          ),
        ),
      ),
    );
  }
}
