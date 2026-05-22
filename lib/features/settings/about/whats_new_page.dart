import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../core/tokens.dart';
import '../../../core/widgets.dart';

class WhatsNewPage extends StatelessWidget {
  const WhatsNewPage({super.key});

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
                const ScreenHeader(title: "What's new"),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      FutureBuilder<PackageInfo>(
                        future: PackageInfo.fromPlatform(),
                        builder: (context, snapshot) {
                          final version = snapshot.data?.version ?? '1.0.0';
                          return _ReleaseNotesCard(
                            version: version,
                            date: 'Initial Release',
                            notes: const [
                              'Bring your own API keys (BYOK) for ultimate privacy.',
                              'Connect directly to major AI providers.',
                              'Locally encrypted chat storage.',
                              'Custom system prompt configurations.',
                              'Premium dark and light themes with vibrant accents.',
                            ],
                          );
                        }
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

class _ReleaseNotesCard extends StatelessWidget {
  final String version;
  final String date;
  final List<String> notes;

  const _ReleaseNotesCard({
    required this.version,
    required this.date,
    required this.notes,
  });

  @override
  Widget build(BuildContext context) {
    return CardBox(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('Version $version', style: AppText.hero('')),
              const SizedBox(width: 8),
              Text(date, style: AppText.caption()),
            ],
          ),
          const SizedBox(height: 16),
          ...notes.map((note) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 6, right: 10),
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: context.appColors.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(note, style: AppText.body(size: 15, h: 1.4)),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}
