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
import '../features/settings/appearance_page.dart';
import '../features/settings/about_page.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (c, s) => const SplashPage()),
    GoRoute(path: '/welcome', builder: (c, s) => const WelcomePage()),
    GoRoute(path: '/first-key', builder: (c, s) => const FirstKeyPage()),
    GoRoute(path: '/home', builder: (c, s) => const HomePage()),
    GoRoute(path: '/chat/:id', builder: (c, s) => ChatPage(chatId: s.pathParameters['id']!)),
    GoRoute(path: '/settings', builder: (c, s) => const SettingsIndexPage()),
    GoRoute(path: '/settings/keys', builder: (c, s) => const ApiProvidersPage()),
    GoRoute(
      path: '/settings/keys/add',
      builder: (c, s) => AddProviderPage(
        initialKeyId: s.uri.queryParameters['keyId'],
        initialProviderSlug: s.uri.queryParameters['provider'],
      ),
    ),
    GoRoute(path: '/settings/keys/details/:keyId', builder: (c, s) => ProviderDetailsPage(keyId: s.pathParameters['keyId']!)),
    GoRoute(path: '/settings/models', builder: (c, s) => const ModelsPage()),
    GoRoute(path: '/settings/system-prompt', builder: (c, s) => const SystemPromptPage()),
    GoRoute(path: '/settings/appearance', builder: (c, s) => const AppearancePage()),
    GoRoute(path: '/settings/about', builder: (c, s) => const AboutPage()),
  ],
);
