import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../state/providers.dart';

class WelcomePage extends ConsumerWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLandscape = MediaQuery.orientationOf(context) == Orientation.landscape;
    return Scaffold(
      backgroundColor: context.appColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(24, 8, 24, isLandscape ? 8 : 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Stack(
                    children: [
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text('Step 1 of 2', style: AppText.body(size: 13, color: context.appColors.textPlaceholder)),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () async {
                            final settings = await ref.read(settingsProvider.future);
                            await ref.read(settingsProvider.notifier).save(settings.copyWith(onboarded: true));
                            if (context.mounted) {
                              context.go('/home');
                            }
                          },
                          child: Text('Skip', style: AppText.body(size: 15, color: context.appColors.textPlaceholder)),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: isLandscape ? 8 : 16),
                  Center(child: ByokLogo(size: isLandscape ? 80 : 120, radius: isLandscape ? 20 : 28, glyphSize: isLandscape ? 36 : 52)),
                  const SizedBox(height: 28),
                  Text('Bring your own key.',
                      textAlign: TextAlign.center,
                      style: AppText.medium(size: isLandscape ? 24 : 30).copyWith(letterSpacing: -0.3)),
                  const SizedBox(height: 10),
                  Text('Pay providers directly. No middlemen, no markup.',
                      textAlign: TextAlign.center,
                      style: AppText.body(size: 16, color: context.appColors.textMuted, h: 1.4)),
                  const SizedBox(height: 32),
                  const _Feature(emoji: '🔒', title: 'Stays on device', body: 'Keys live in your device keystore. Never sent to us.'),
                  const SizedBox(height: 12),
                  const _Feature(emoji: '⚡', title: 'Any provider', body: 'OpenAI, Anthropic, Qwen, Mistral, Google, or your own endpoint.'),
                  const SizedBox(height: 12),
                  const _Feature(emoji: '💰', title: 'Pay-as-you-go', body: "Use the providers' rates directly. No subscription."),
                  const SizedBox(height: 32),
                  PrimaryPillButton(label: 'Get started', onTap: () => context.push('/first-key')),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(width: 24, height: 6, decoration: BoxDecoration(color: context.appColors.accent, borderRadius: BorderRadius.circular(3))),
                      const SizedBox(width: 6),
                      Container(width: 6, height: 6, decoration: BoxDecoration(color: context.appColors.divider, shape: BoxShape.circle)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  final String emoji, title, body;
  const _Feature({required this.emoji, required this.title, required this.body});
  @override
  Widget build(BuildContext context) {
    return CardBox(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: context.appColors.infoBg, borderRadius: BorderRadius.circular(12)),
            alignment: Alignment.center,
            child: Text(emoji, style: const TextStyle(fontSize: 18)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.medium(size: 16)),
                const SizedBox(height: 2),
                Text(body, style: AppText.body(size: 13, color: context.appColors.textPlaceholder, h: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
