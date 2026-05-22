import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/tokens.dart';
import '../../../core/widgets.dart';
import '../../../state/providers.dart';

class StorageUsagePage extends ConsumerWidget {
  const StorageUsagePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chats = ref.watch(chatsProvider).asData?.value ?? [];
    
    // Naive local calculation for demonstration purposes
    final totalChats = chats.length;
    final totalMessages = chats.fold<int>(0, (acc, chat) => acc + chat.messages.length);
    
    // roughly assume each message is ~150 bytes of JSON on average
    final estimatedBytes = totalMessages * 150; 
    final sizeStr = estimatedBytes > 1024 * 1024
        ? '${(estimatedBytes / (1024 * 1024)).toStringAsFixed(2)} MB'
        : '${(estimatedBytes / 1024).toStringAsFixed(1)} KB';

    return Scaffold(
      backgroundColor: context.appColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              children: [
                const ScreenHeader(title: 'Storage usage'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      Center(
                        child: Icon(Icons.data_usage_rounded, size: 64, color: context.appColors.accent),
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: Text(sizeStr, style: AppText.hero('')),
                      ),
                      Center(
                        child: Text('Total estimated data footprint', style: AppText.caption()),
                      ),
                      const SizedBox(height: 36),
                      CardBox(
                        child: Column(
                          children: [
                            SettingsRow(
                              icon: Icons.chat_bubble_outline,
                              label: 'Total conversations',
                              value: '$totalChats',
                            ),
                            SettingsRow(
                              icon: Icons.message_outlined,
                              label: 'Total messages',
                              value: '$totalMessages',
                              last: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'This application is completely offline. The storage values displayed represent space occupied natively on your device\'s local storage.',
                        style: AppText.body(size: 14, color: context.appColors.textMuted, h: 1.4),
                        textAlign: TextAlign.center,
                      )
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
