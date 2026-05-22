import 'package:flutter/material.dart';
import '../../../core/tokens.dart';
import '../../../core/widgets.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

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
                const ScreenHeader(title: 'Privacy policy'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
                    children: [
                      Text('Last updated: Today', style: AppText.caption()),
                      const SizedBox(height: 24),
                      Text('1. Local First', style: AppText.hero('')),
                      const SizedBox(height: 12),
                      Text(
                        'BYOK is a completely local application. All of your API keys, chat history, and application settings are stored securely on your device. We do not operate any servers, nor do we sync your data to the cloud.',
                        style: AppText.body(size: 15, h: 1.5, color: context.appColors.textMuted),
                      ),
                      const SizedBox(height: 32),
                      Text('2. API Communications', style: AppText.hero('')),
                      const SizedBox(height: 12),
                      Text(
                        'When you send a message, the app communicates directly with the respective AI provider\'s official API (e.g., OpenAI, Anthropic, Google). Your data is subject to the privacy policies of those individual providers. BYOK acts solely as a direct client.',
                        style: AppText.body(size: 15, h: 1.5, color: context.appColors.textMuted),
                      ),
                      const SizedBox(height: 32),
                      Text('3. Analytics and Tracking', style: AppText.hero('')),
                      const SizedBox(height: 12),
                      Text(
                        'We do not collect any analytics, crash reports, or telemetric data. There are no third-party trackers inside this application.',
                        style: AppText.body(size: 15, h: 1.5, color: context.appColors.textMuted),
                      ),
                      const SizedBox(height: 32),
                      Text('4. Your Consent', style: AppText.hero('')),
                      const SizedBox(height: 12),
                      Text(
                        'By using BYOK, you agree to this Privacy Policy. Since the app is completely local, you have full control over your data and can delete it at any time by uninstalling the application or using the "Clear all chats" feature.',
                        style: AppText.body(size: 15, h: 1.5, color: context.appColors.textMuted),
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
