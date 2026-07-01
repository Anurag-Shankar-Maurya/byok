import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/tool_engine.dart';
import 'prompt_picker_sheet.dart';
import 'system_prompt_picker_sheet.dart';

void showAttachSheet(
  BuildContext context, {
  required ValueChanged<MessagePart> onAttachmentAdded,
  required ValueChanged<String> onPromptPicked,
}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => AttachSheet(
      parentContext: context,
      onAttachmentAdded: onAttachmentAdded,
      onPromptPicked: onPromptPicked,
    ),
  );
}

class AttachSheet extends StatelessWidget {
  final BuildContext parentContext;
  final ValueChanged<MessagePart> onAttachmentAdded;
  final ValueChanged<String> onPromptPicked;

  const AttachSheet({
    super.key,
    required this.parentContext,
    required this.onAttachmentAdded,
    required this.onPromptPicked,
  });

  Future<void> _pickImage(BuildContext context, ImageSource source) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 1024,
      );
      if (pickedFile == null) return;

      final bytes = await pickedFile.readAsBytes();
      final base64String = base64Encode(bytes);
      
      // We pass the base64-encoded data string directly as the ImagePart uri
      onAttachmentAdded(ImagePart('data:image/jpeg;base64,$base64String'));
      
      if (context.mounted) Navigator.pop(context);
    } catch (e) {
      if (context.mounted) {
        _showError(context, 'Failed to pick image: $e');
      }
    }
  }

  Future<void> _pickFile(BuildContext context) async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.any,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      final bytes = file.bytes;
      if (bytes == null) return;

      // Base64 encode the file data for transport
      final base64Data = base64Encode(bytes);
      final mimeType = file.extension ?? 'bin';
      
      onAttachmentAdded(FilePart(
        file.name,
        'data:application/$mimeType;base64,$base64Data',
        file.size,
      ));

      if (context.mounted) Navigator.pop(context);
    } catch (e) {
      if (context.mounted) {
        _showError(context, 'Failed to pick file: $e');
      }
    }
  }

  Future<void> _pasteFromClipboard(BuildContext context) async {
    try {
      final cd = await Clipboard.getData('text/plain');
      final text = cd?.text?.trim() ?? '';
      if (text.isEmpty) {
        if (context.mounted) {
          _showError(context, 'Clipboard is empty');
        }
        return;
      }

      // Always attach as a document context (Continue from clipboard functionality)
      onAttachmentAdded(FilePart(
        'clipboard_snippet.txt',
        'data:application/txt;base64,${base64Encode(utf8.encode(text))}',
        text.length,
      ));

      if (context.mounted) Navigator.pop(context);
    } catch (e) {
      if (context.mounted) {
        _showError(context, 'Failed to read clipboard: $e');
      }
    }
  }

  void _showWebSearchDialog(BuildContext sheetContext) {
    Navigator.pop(sheetContext); // Close sheet first
    final controller = TextEditingController();

    showDialog(
      context: parentContext,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.appColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Image.asset('assets/duckduckgo_logo.png', width: 24, height: 24, fit: BoxFit.contain),
            ),
            const SizedBox(width: 8),
            Text('DuckDuckGo Search', style: AppText.medium(size: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter a search query to pull real-time DuckDuckGo snippets and attach them directly to your message context.',
              style: AppText.body(size: 13, color: ctx.appColors.textMuted).copyWith(height: 1.45),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: ctx.appColors.bg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ctx.appColors.dividerSoft),
              ),
              child: TextField(
                controller: controller,
                autofocus: true,
                style: AppText.body(size: 15),
                decoration: InputDecoration(
                  hintText: 'e.g., Flutter GoRouter pop transition',
                  hintStyle: AppText.caption(color: ctx.appColors.textPlaceholder),
                  border: InputBorder.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: AppText.medium(size: 14, color: ctx.appColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: ctx.appColors.accent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              final query = controller.text.trim();
              if (query.isEmpty) return;
              
              Navigator.pop(ctx);
              _executeSearch(query);
            },
            child: Text('Search', style: AppText.medium(size: 14)),
          ),
        ],
      ),
    );
  }

  Future<void> _executeSearch(String query) async {
    BuildContext? dialogContext;
    // Show a small loading overlay
    showDialog(
      context: parentContext,
      barrierDismissible: false,
      builder: (ctx) {
        dialogContext = ctx;
        return Center(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: ctx.appColors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: ctx.appColors.accent),
                const SizedBox(height: 16),
                Text('Searching the web...', style: AppText.medium(size: 14)),
              ],
            ),
          ),
        );
      },
    );

    try {
      final results = await ToolEngine.searchWeb(query);

      if (dialogContext != null && dialogContext!.mounted) {
        Navigator.pop(dialogContext!); // Dismiss loading overlay
      }

      if (parentContext.mounted) {
        if (results.isEmpty) {
          _showError(parentContext, 'No search results found.');
          return;
        }

        // Format results into a beautiful text JSON context attachment
        final jsonString = const JsonEncoder.withIndent('  ').convert(
          results.map((r) => r.toJson()).toList(),
        );

        onAttachmentAdded(FilePart(
          'search_results_${query.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_')}.json',
          'data:application/json;base64,${base64Encode(utf8.encode(jsonString))}',
          jsonString.length,
        ));

        ScaffoldMessenger.of(parentContext).showSnackBar(
          SnackBar(
            content: Text('Attached top 5 web results for "$query"'),
            backgroundColor: parentContext.appColors.accent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (dialogContext != null && dialogContext!.mounted) {
        Navigator.pop(dialogContext!); // Dismiss loading overlay
      }
      if (parentContext.mounted) {
        _showError(parentContext, 'Search failed: ${e.toString()}');
      }
    }
  }

  void _showWikipediaSearchDialog(BuildContext sheetContext) {
    Navigator.pop(sheetContext); // Close sheet first
    final controller = TextEditingController();

    showDialog(
      context: parentContext,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.appColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Image.asset('assets/wikipedia_logo.png', width: 24, height: 24, fit: BoxFit.contain),
            ),
            const SizedBox(width: 8),
            Text('Wikipedia Search', style: AppText.medium(size: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter a query to search Wikipedia articles and attach the summaries directly to your message context.',
              style: AppText.body(size: 13, color: ctx.appColors.textMuted).copyWith(height: 1.45),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: ctx.appColors.bg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ctx.appColors.dividerSoft),
              ),
              child: TextField(
                controller: controller,
                autofocus: true,
                style: AppText.body(size: 15),
                decoration: InputDecoration(
                  hintText: 'e.g., Flutter (software)',
                  hintStyle: AppText.caption(color: ctx.appColors.textPlaceholder),
                  border: InputBorder.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: AppText.medium(size: 14, color: ctx.appColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: ctx.appColors.accent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              final query = controller.text.trim();
              if (query.isEmpty) return;
              
              Navigator.pop(ctx);
              _executeWikipediaSearch(query);
            },
            child: Text('Search', style: AppText.medium(size: 14)),
          ),
        ],
      ),
    );
  }

  Future<void> _executeWikipediaSearch(String query) async {
    BuildContext? dialogContext;
    // Show a small loading overlay
    showDialog(
      context: parentContext,
      barrierDismissible: false,
      builder: (ctx) {
        dialogContext = ctx;
        return Center(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: ctx.appColors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: ctx.appColors.accent),
                const SizedBox(height: 16),
                Text('Searching Wikipedia...', style: AppText.medium(size: 14)),
              ],
            ),
          ),
        );
      },
    );

    try {
      final results = await ToolEngine.searchWikipedia(query);

      if (dialogContext != null && dialogContext!.mounted) {
        Navigator.pop(dialogContext!); // Dismiss loading overlay
      }

      if (parentContext.mounted) {
        if (results.isEmpty) {
          _showError(parentContext, 'No Wikipedia results found.');
          return;
        }

        // Format results into a beautiful text JSON context attachment
        final jsonString = const JsonEncoder.withIndent('  ').convert(
          results.map((r) => r.toJson()).toList(),
        );

        onAttachmentAdded(FilePart(
          'wikipedia_results_${query.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_')}.json',
          'data:application/json;base64,${base64Encode(utf8.encode(jsonString))}',
          jsonString.length,
        ));

        ScaffoldMessenger.of(parentContext).showSnackBar(
          SnackBar(
            content: Text('Attached top Wikipedia results for "$query"'),
            backgroundColor: parentContext.appColors.accent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (dialogContext != null && dialogContext!.mounted) {
        Navigator.pop(dialogContext!); // Dismiss loading overlay
      }
      if (parentContext.mounted) {
        _showError(parentContext, 'Wikipedia search failed: ${e.toString()}');
      }
    }
  }

  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: context.appColors.danger,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.only(bottom: 32),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BottomSheetHandle(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Text('Attach', style: AppText.medium(size: 18)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _GridButton(
                  icon: Icons.camera_alt_outlined,
                  label: 'Camera',
                  onTap: () => _pickImage(context, ImageSource.camera),
                ),
                _GridButton(
                  icon: Icons.image_outlined,
                  label: 'Photo',
                  onTap: () => _pickImage(context, ImageSource.gallery),
                ),
                _GridButton(
                  icon: Icons.description_outlined,
                  label: 'File',
                  onTap: () => _pickFile(context),
                ),
                _GridButton(
                  icon: Icons.content_paste_outlined,
                  label: 'Clipboard',
                  onTap: () => _pasteFromClipboard(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: context.appColors.dividerSofter, indent: 20, endIndent: 20),
          const SizedBox(height: 4),
          _Row(
            icon: Icons.chat_bubble_outline,
            title: 'Reply with template',
            subtitle: 'Choose from saved prompts in settings',
            onTap: () {
              Navigator.pop(context); // Close attach sheet
              showPromptPickerSheet(
                context,
                onPromptPicked: onPromptPicked,
              );
            },
          ),
          _Row(
            icon: Icons.psychology_outlined,
            title: 'System instruction',
            subtitle: 'Configure persona, constraints, or tone',
            onTap: () {
              Navigator.pop(context); // Close attach sheet
              showSystemPromptPickerSheet(context);
            },
          ),
          _Row(
            imageAsset: 'assets/duckduckgo_logo.png',
            title: 'Web search (DuckDuckGo)',
            subtitle: 'Search the web for real-time information',
            onTap: () => _showWebSearchDialog(context),
          ),
          _Row(
            imageAsset: 'assets/wikipedia_logo.png',
            title: 'Wikipedia search',
            subtitle: 'Query Wikipedia articles and summaries',
            onTap: () => _showWikipediaSearchDialog(context),
          ),
        ],
      ),
     ),
    );
  }
}

class _GridButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _GridButton({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Column(
            children: [
              Container(
                height: 56,
                decoration: BoxDecoration(
                  color: context.appColors.infoBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.appColors.dividerSofter, width: 0.5),
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: 24,
                  color: context.appColors.accent,
                ),
              ),
              const SizedBox(height: 8),
              Text(label, style: AppText.body(size: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final IconData? icon;
  final String? imageAsset;
  final String title, subtitle;
  final VoidCallback onTap;

  const _Row({
    this.icon,
    this.imageAsset,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: context.appColors.infoBg,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: imageAsset != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.asset(
                        imageAsset!,
                        width: 24,
                        height: 24,
                        fit: BoxFit.contain,
                      ),
                    )
                  : Icon(icon, size: 20, color: context.appColors.accent),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.medium(size: 15)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppText.caption()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
