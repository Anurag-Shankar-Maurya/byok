import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/tokens.dart';
import '../../../core/widgets.dart';

class FeedbackPage extends StatefulWidget {
  const FeedbackPage({super.key});

  @override
  State<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends State<FeedbackPage> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (_ctrl.text.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Feedback received. Thank you!', style: AppText.medium(size: 14, color: Colors.white)),
        backgroundColor: context.appColors.accent,
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.of(context).pop();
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
                const ScreenHeader(title: 'Send feedback'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      Text(
                        'We would love to hear your thoughts, suggestions, or bug reports to help improve the app.',
                        style: AppText.body(size: 15, color: context.appColors.textMuted, h: 1.4),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        decoration: BoxDecoration(
                          color: context.appColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: context.appColors.dividerSoft),
                        ),
                        child: TextField(
                          controller: _ctrl,
                          maxLines: 8,
                          style: AppText.body(size: 16),
                          decoration: InputDecoration(
                            hintText: 'Type your feedback here...',
                            hintStyle: AppText.body(color: context.appColors.textPlaceholder),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.all(16),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(height: 24),
                      PrimaryPillButton(
                        label: 'Submit feedback',
                        icon: Icons.send,
                        onTap: _ctrl.text.trim().isNotEmpty ? _submit : null,
                      ),
                      const SizedBox(height: 24),
                      Center(
                        child: Text(
                          'OR',
                          style: AppText.medium(size: 14, color: context.appColors.textPlaceholder),
                        ),
                      ),
                      const SizedBox(height: 24),
                      SecondaryPillButton(
                        label: 'Rate on Play Store',
                        icon: Icons.star_rate_rounded,
                        onTap: () {
                          launchUrl(
                            Uri.parse('https://play.google.com/store/apps/details?id=com.codegems.byok'),
                            mode: LaunchMode.externalApplication,
                          );
                        },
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
