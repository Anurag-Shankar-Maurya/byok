import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../features/onboarding/splash_page.dart';
import '../features/onboarding/welcome_page.dart';
import '../features/onboarding/first_key_page.dart';
import '../features/home/home_page.dart';
import '../features/chat/chat_page.dart';
import '../features/settings/settings_index_page.dart';
import '../features/settings/api_providers_page.dart';
import '../features/settings/add_provider_page.dart';
import '../features/settings/provider_details_page.dart';
import '../features/settings/models_page.dart';
import '../features/settings/system_prompt_page.dart';
import '../features/settings/prompt_templates_page.dart';
import '../features/settings/appearance_page.dart';
import '../features/settings/about_page.dart';
import '../features/settings/about/whats_new_page.dart';
import '../features/settings/about/feedback_page.dart';
import '../features/settings/about/licenses_page.dart';
import '../features/settings/about/privacy_policy_page.dart';
import '../features/settings/data_storage_page.dart';
import '../features/settings/data/storage_usage_page.dart';
import '../features/settings/data/export_data_page.dart';
import '../features/settings/data/import_data_page.dart';
import '../features/chat/mermaid_view_page.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: const SplashPage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) => FadeTransition(opacity: animation, child: child),
      ),
    ),
    _slideRoute('/welcome', const WelcomePage()),
    _slideRoute('/first-key', const FirstKeyPage()),
    _slideRoute('/home', const HomePage()),
    GoRoute(
      path: '/chat/:id',
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: ChatPage(chatId: state.pathParameters['id']!),
        transitionDuration: const Duration(milliseconds: 400),
        transitionsBuilder: (context, animation, secondaryAnimation, child) => _slideTransition(animation, child),
      ),
    ),
    _slideRoute('/settings', const SettingsIndexPage()),
    _slideRoute('/settings/keys', const ApiProvidersPage()),
    GoRoute(
      path: '/settings/keys/add',
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: AddProviderPage(
          initialKeyId: state.uri.queryParameters['keyId'],
          initialProviderSlug: state.uri.queryParameters['provider'],
        ),
        transitionDuration: const Duration(milliseconds: 400),
        transitionsBuilder: (context, animation, secondaryAnimation, child) => _slideTransition(animation, child),
      ),
    ),
    GoRoute(
      path: '/settings/keys/details/:keyId',
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: ProviderDetailsPage(keyId: state.pathParameters['keyId']!),
        transitionDuration: const Duration(milliseconds: 400),
        transitionsBuilder: (context, animation, secondaryAnimation, child) => _slideTransition(animation, child),
      ),
    ),
    _slideRoute('/settings/models', const ModelsPage()),
    _slideRoute('/settings/system-prompt', const SystemPromptPage()),
    _slideRoute('/settings/templates', const PromptTemplatesPage()),
    _slideRoute('/settings/appearance', const AppearancePage()),
    _slideRoute('/settings/data', const DataStoragePage()),
    _slideRoute('/settings/data/usage', const StorageUsagePage()),
    _slideRoute('/settings/data/export', const ExportDataPage()),
    _slideRoute('/settings/data/import', const ImportDataPage()),
    _slideRoute('/settings/about', const AboutPage()),
    _slideRoute('/settings/about/whats-new', const WhatsNewPage()),
    _slideRoute('/settings/about/feedback', const FeedbackPage()),
    _slideRoute('/settings/about/licenses', const LicensesPage()),
    _slideRoute('/settings/about/privacy', const PrivacyPolicyPage()),
    GoRoute(
      path: '/mermaid-view',
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: MermaidViewPage(code: state.extra as String),
        transitionDuration: const Duration(milliseconds: 400),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            _slideTransition(animation, child),
      ),
    ),
  ],
);

GoRoute _slideRoute(String path, Widget child) {
  return GoRoute(
    path: path,
    pageBuilder: (context, state) => CustomTransitionPage(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 400),
      transitionsBuilder: (context, animation, secondaryAnimation, child) => _slideTransition(animation, child),
    ),
  );
}

Widget _slideTransition(Animation<double> animation, Widget child) {
  return FadeTransition(
    opacity: animation,
    child: SlideTransition(
      position: animation.drive(
        Tween<Offset>(begin: const Offset(0.08, 0), end: Offset.zero).chain(CurveTween(curve: Curves.easeOutCubic)),
      ),
      child: child,
    ),
  );
}
