import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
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
                          children: const [
                            SettingsRow(icon: Symbols.celebration, label: "What's new"),
                            SettingsRow(icon: Symbols.feedback, label: 'Send feedback'),
                            SettingsRow(icon: Symbols.menu_book, label: 'Open source licences'),
                            SettingsRow(icon: Symbols.privacy_tip, label: 'Privacy policy', last: true),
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
