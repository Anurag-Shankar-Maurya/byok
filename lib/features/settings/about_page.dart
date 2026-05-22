import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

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
                const ScreenHeader(title: 'About'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    children: [
                      const SizedBox(height: 24),
                      const Center(child: ByokLogo(size: 96, radius: 24, glyphSize: 44)),
                      const SizedBox(height: 18),
                      Center(child: Text('BYOK', style: AppText.medium(size: 24).copyWith(letterSpacing: 0.96))),
                      const SizedBox(height: 4),
                      Center(
                        child: FutureBuilder<PackageInfo>(
                          future: PackageInfo.fromPlatform(),
                          builder: (_, snap) {
                            final v = snap.data;
                            return Text(
                              v == null ? 'Version 1.0.0' : 'Version ${v.version} · build ${v.buildNumber}',
                              style: AppText.body(size: 13, color: context.appColors.textPlaceholder),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 36),
                      CardBox(
                        child: Column(
                          children: [
                            SettingsRow(icon: Icons.celebration_outlined, label: "What's new", onTap: () => context.push('/settings/about/whats-new')),
                            SettingsRow(icon: Icons.feedback_outlined, label: 'Send feedback', onTap: () => context.push('/settings/about/feedback')),
                            SettingsRow(icon: Icons.menu_book_outlined, label: 'Open source licences', onTap: () => context.push('/settings/about/licenses')),
                            SettingsRow(icon: Icons.privacy_tip_outlined, label: 'Privacy policy', last: true, onTap: () => context.push('/settings/about/privacy')),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      Center(child: Text('Made with care.', style: AppText.body(size: 12, color: context.appColors.textPlaceholder))),
                      const SizedBox(height: 4),
                      Center(child: Text('Your keys, your data, your device.', style: AppText.body(size: 12, color: context.appColors.textPlaceholder))),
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
