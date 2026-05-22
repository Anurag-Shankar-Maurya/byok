import 'package:flutter/material.dart';
import '../../../core/tokens.dart';
import '../../../core/widgets.dart';

class LicensesPage extends StatelessWidget {
  const LicensesPage({super.key});

  @override
  Widget build(BuildContext context) {
    // We can use the native Flutter LicensePage, but since we want to
    // wrap it nicely in our UI, we can launch it or we can just build a placeholder
    // that launches the native page on load. Actually, the easiest way is to use
    // LicenseRegistry or just push the Material LicensePage directly from about_page,
    // but the user asked for 4 distinct pages. We'll build a wrapper.
    
    return Theme(
      // We force the theme to ensure the native LicensePage looks good
      data: Theme.of(context).copyWith(
        appBarTheme: AppBarTheme(
          backgroundColor: context.appColors.bg,
          iconTheme: IconThemeData(color: context.appColors.textPrimary),
          titleTextStyle: AppText.medium(size: 20, color: context.appColors.textPrimary),
          elevation: 0,
        ),
        cardColor: context.appColors.surface,
      ),
      child: LicensePage(
        applicationName: 'BYOK',
        applicationVersion: '1.0.0',
        applicationIcon: const Padding(
          padding: EdgeInsets.all(16.0),
          child: ByokLogo(size: 64, radius: 16, glyphSize: 32),
        ),
        applicationLegalese: 'Your keys, your data, your device.',
      ),
    );
  }
}
