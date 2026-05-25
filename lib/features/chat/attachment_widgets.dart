import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/tokens.dart';
import 'image_preview_page.dart';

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
        border: Border.all(color: context.appColors.divider, width: 0.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openImagePreview(context, uri: uri),
        child: Hero(
          tag: uri,
          child: imageWidget,
        ),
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
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.appColors.divider, width: 0.5),
      ),
      child: InkWell(
        onTap: () {
          // Launch file using url_launcher or open_file
          debugPrint('Tapped file $uri');
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.insert_drive_file_outlined, color: context.appColors.accent, size: 28),
            const SizedBox(width: 12),
            Flexible(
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
                    style: AppText.body(size: 12, color: mutedColor),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
