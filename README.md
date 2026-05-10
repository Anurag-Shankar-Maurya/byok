# BYOK — Bring Your Own Key

A privacy-first, multi-provider AI chat client for Android and iOS. BYOK lets you talk to 30+ large language model providers using your own API keys. Conversations and credentials never leave your device — there is no backend, no account, and no telemetry.

---

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Supported Providers](#supported-providers)
- [Screenshots](#screenshots)
- [Architecture](#architecture)
- [Project Structure](#project-structure)
- [Tech Stack](#tech-stack)
- [Getting Started](#getting-started)
- [Building a Release](#building-a-release)
- [Configuration](#configuration)
- [Privacy](#privacy)
- [Contributing](#contributing)
- [License](#license)

---

## Overview

BYOK ("Bring Your Own Key") is a Flutter application that acts as a thin, secure client between you and the LLM provider of your choice. Instead of paying a subscription to a chat service that proxies your requests, you supply your own API key per provider and pay the provider directly at metered rates.

The app is designed around three principles:

1. **Local-only data** — chats, settings, and keys stay in device storage.
2. **Provider neutrality** — any OpenAI-compatible endpoint can be added.
3. **Minimal surface area** — no telemetry, no analytics, no server.

## Features

- **Multi-provider chat** — connect to 30+ LLM providers via OpenAI-compatible APIs.
- **Streaming responses** — token-by-token streaming with a one-tap abort.
- **Conversation management** — create, rename, pin, and delete chats; full history persisted locally.
- **Per-chat system prompts** — set a global default or override per conversation.
- **Model picker** — browse models per provider and enable/disable individually.
- **Markdown rendering** — code blocks, lists, tables, and inline formatting in responses.
- **Theming** — light/dark mode with six accent color presets, Material Design 3.
- **Secure key storage** — API keys stored in the platform keystore via `flutter_secure_storage`.
- **Onboarding flow** — splash, welcome, and guided first-key setup.
- **Offline-friendly** — UI and chat history are fully usable without a network connection.

## Supported Providers

The provider catalog is defined in [assets/providers.json](assets/providers.json) and includes (non-exhaustive): OpenAI, Anthropic, Google AI, Groq, Mistral, Together AI, Fireworks, DeepSeek, Perplexity, OpenRouter, SambaNova, Arcee AI, Cohere, xAI, Cerebras, Hyperbolic, Nebius, Novita, Lepton, DeepInfra, and others. Any provider exposing an OpenAI-compatible `/v1/chat/completions` endpoint can be added by editing the catalog.

## Screenshots

> Add screenshots to `assets/screenshots/` and reference them here.

## Architecture

BYOK uses a clean three-layer architecture wired together with Riverpod:

```
┌─────────────────────────────────────────────┐
│ Features (UI)                               │
│   chat · onboarding · settings · drawer     │
└──────────────────────┬──────────────────────┘
                       │ watches/reads
┌──────────────────────▼──────────────────────┐
│ State (Riverpod AsyncNotifiers)             │
│   KeysNotifier · ChatsNotifier · Settings…  │
└──────────────────────┬──────────────────────┘
                       │ delegates to
┌──────────────────────▼──────────────────────┐
│ Data (Repositories + Adapters)              │
│   ChatRepository · KeyRepository · …        │
│   OpenAIAdapter · ClarifaiAdapter · …       │
└─────────────────────────────────────────────┘
```

- **Adapter pattern** — [lib/data/adapters.dart](lib/data/adapters.dart) abstracts per-provider quirks behind a common `ChatAdapter` interface.
- **Provider catalog** — [assets/providers.json](assets/providers.json) is loaded at startup; it carries metadata such as base URL, pricing, and data-handling policy.
- **Persistence** — `SharedPreferences` for chats and settings, `flutter_secure_storage` for keys.
- **Routing** — declarative routes with custom fade/slide transitions in [lib/app/router.dart](lib/app/router.dart).

## Project Structure

```
lib/
├── app/          App shell: router, theme, top-level config
├── core/         Design tokens (colors, typography), reusable widgets
├── data/         Repositories, adapters, models, provider catalog loader
├── state/        Riverpod providers and AsyncNotifiers
├── features/
│   ├── chat/         Chat UI, composer, markdown renderer, model picker
│   ├── onboarding/   Splash, welcome, first API-key setup
│   ├── settings/     Keys, models, appearance, system prompt, about
│   ├── drawer/       Side navigation
│   └── home/         Chat list and home screen
└── main.dart     Entry point
```

Key files:

- [lib/main.dart](lib/main.dart) — app entry point
- [lib/app/router.dart](lib/app/router.dart) — GoRouter configuration
- [lib/state/providers.dart](lib/state/providers.dart) — Riverpod providers
- [lib/data/adapters.dart](lib/data/adapters.dart) — provider adapters
- [lib/data/models.dart](lib/data/models.dart) — domain models
- [lib/features/chat/chat_page.dart](lib/features/chat/chat_page.dart) — chat screen

## Tech Stack

| Concern          | Choice                                              |
|------------------|-----------------------------------------------------|
| Language         | Dart `^3.11.5`                                      |
| Framework        | Flutter (Material Design 3)                         |
| State management | `flutter_riverpod` ^3.3.1                           |
| Routing          | `go_router` ^17.2.2                                 |
| HTTP             | `http` ^1.2.2 (with streamed responses)             |
| Secure storage   | `flutter_secure_storage` ^10.0.0                    |
| Local storage    | `shared_preferences` ^2.3.3                         |
| Markdown         | `flutter_markdown` ^0.6.21                          |
| Icons / fonts    | `material_symbols_icons`, `google_fonts`            |
| IDs              | `uuid` ^4.5.1                                       |

See [pubspec.yaml](pubspec.yaml) for the full list.

## Getting Started

### Prerequisites

- Flutter SDK (Dart `^3.11.5` — Flutter 3.24+ recommended)
- Android Studio or Xcode for platform builds
- A device or emulator/simulator

### Setup

```bash
# 1. Clone
git clone <repo-url> byok && cd byok

# 2. Install dependencies
flutter pub get

# 3. (Optional) Regenerate launcher icons
dart run flutter_launcher_icons

# 4. Run
flutter run
```

On first launch the app walks you through adding an API key for at least one provider. Keys are written to the platform secure store; they are never logged or transmitted to any server other than the provider you choose.

## Building a Release

### Android

Release builds are signed using a properties file at `android/key.properties`:

```properties
storeFile=/absolute/path/to/keystore.jks
storePassword=...
keyAlias=...
keyPassword=...
```

The signing config is wired in [android/app/build.gradle.kts](android/app/build.gradle.kts). Build with:

```bash
flutter build apk --release
# or
flutter build appbundle --release
```

`key.properties` is gitignored — never commit your keystore or its passwords.

### iOS

```bash
flutter build ipa --release
```

Open `ios/Runner.xcworkspace` in Xcode to configure signing and capabilities for your team.

## Configuration

- **Provider catalog** — edit [assets/providers.json](assets/providers.json) to add or remove providers. Each entry describes the base URL, display metadata, pricing notes, and data policy shown in the UI.
- **App icon** — replace `assets/byoklogo.png` and re-run `dart run flutter_launcher_icons`.
- **Theme** — accent presets and typography tokens live under [lib/core/](lib/core/).

## Privacy

BYOK does not operate any backend. The only network requests it issues are to the LLM provider whose key you have configured, for the message you have sent. There is no analytics SDK, crash reporter, or remote configuration.

See [PRIVACY_POLICY.md](PRIVACY_POLICY.md) for the full policy.

## Contributing

Issues and pull requests are welcome. Before submitting a PR:

```bash
flutter analyze
flutter test
```

Please keep changes focused and include a short description of intent.

## License

Copyright © Anurag Shankar Maurya. All rights reserved.

> Replace this section with an SPDX license identifier (e.g. MIT, Apache-2.0) and add a `LICENSE` file if you intend to open-source the project.
