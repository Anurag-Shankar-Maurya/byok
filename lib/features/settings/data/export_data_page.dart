import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/tokens.dart';
import '../../../core/widgets.dart';

class ExportDataPage extends ConsumerStatefulWidget {
  const ExportDataPage({super.key});

  @override
  ConsumerState<ExportDataPage> createState() => _ExportDataPageState();
}

class _ExportDataPageState extends ConsumerState<ExportDataPage> {
  bool _exporting = false;

  void _export() async {
    setState(() => _exporting = true);
    
    // Simulate export delay
    await Future.delayed(const Duration(seconds: 2));
    
    if (!mounted) return;
    setState(() => _exporting = false);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Mock Export complete: byok_backup.json created', style: AppText.medium(size: 14, color: Colors.white)),
        backgroundColor: context.appColors.accent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              children: [
                const ScreenHeader(title: 'Export backup'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      Text(
                        'Export a secure .json file containing your chats, configurations, and API keys. You can use this file to restore your data later.',
                        style: AppText.body(size: 15, color: context.appColors.textMuted, h: 1.4),
                      ),
                      const SizedBox(height: 24),
                      if (_exporting)
                        const Center(child: CircularProgressIndicator())
                      else
                        PrimaryPillButton(
                          label: 'Generate export file',
                          icon: Icons.file_download_outlined,
                          onTap: _export,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
