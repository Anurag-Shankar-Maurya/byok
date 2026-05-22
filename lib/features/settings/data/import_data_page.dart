import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/tokens.dart';
import '../../../core/widgets.dart';

class ImportDataPage extends ConsumerStatefulWidget {
  const ImportDataPage({super.key});

  @override
  ConsumerState<ImportDataPage> createState() => _ImportDataPageState();
}

class _ImportDataPageState extends ConsumerState<ImportDataPage> {
  void _import() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Mock Import: Please select a valid byok_backup.json file.', style: AppText.medium(size: 14, color: Colors.white)),
        backgroundColor: context.appColors.warnBg,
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
                const ScreenHeader(title: 'Import backup'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: context.appColors.warnBg.withValues(alpha: 0.1),
                          border: Border.all(color: context.appColors.warnBg.withValues(alpha: 0.3)),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.warning_amber_rounded, color: context.appColors.warnText, size: 24),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Importing a backup will merge with your existing chats. If a chat ID conflicts, the imported version will overwrite the local one.',
                                style: AppText.body(size: 14, color: context.appColors.warnText, h: 1.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      SecondaryPillButton(
                        label: 'Select backup file',
                        icon: Icons.upload_file_outlined,
                        onTap: _import,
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
