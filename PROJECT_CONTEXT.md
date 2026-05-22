# BYOK — Bring Your Own Key (Project Context)

A structured, privacy-first, serverless, multi-provider AI chat client built using **Flutter (Dart)** for iOS and Android. This document serves as a complete technical reference and developer context.

---

## 🏗️ Architectural Paradigm

BYOK is designed around a **clean three-layer architecture** with strict separation of concerns, coordinated by **Riverpod** for state and context injection.

```mermaid
graph TD
    %% UI Feature Layer
    subgraph UI ["1. Features Layer (UI)"]
        ChatPage["Chat UI & composer.dart"]
        HomePage["Home Screen & prompt_tiles"]
        Onboarding["Onboarding (Splash, Welcome, First Key)"]
        Settings["Settings (Keys, Models, Theme, Prompt)"]
        Drawer["Side Drawer & chat_history"]
    end

    %% State Layer
    subgraph State ["2. State Management (Riverpod)"]
        keysProvider["keysProvider (AsyncNotifier)"]
        chatsProvider["chatsProvider (AsyncNotifier)"]
        settingsProvider["settingsProvider (AsyncNotifier)"]
        accentColorProvider["accentColorProvider (Provider)"]
    end

    %% Data Layer
    subgraph Data ["3. Data & Core Repositories"]
        KeyRepo["KeyRepository (Secure Store)"]
        ChatRepo["ChatRepository (Preferences)"]
        SettingsRepo["SettingsRepository (Preferences)"]
        Catalog["ProviderCatalog (JSON loader)"]
        Adapters["AdapterFactory (Unified Adapter)"]
    end

    %% Interactions
    UI -->|Reads / Watches| State
    State -->|Calls / Modifies| Data
    Data -->|Keystore Encryption| OSKeys["Platform Keystore (Keystore/Keychain)"]
    Data -->|Saves Settings & Chat| SharedPrefs["Shared Preferences"]
    Data -->|SSE Streaming| LLMProvider["LLM HTTP Endpoints (OpenAI, Anthropic, Gemini)"]
```

---

## 🎨 Theme & Typography Design System (`lib/core/tokens.dart`)

The app has a highly tailored visual language, built using a custom dynamic theme extension.

### 1. Dynamic Harmonized Colors (`AppTheme`)
Instead of static colors, the theme dynamically computes light/dark variants based on a selected **seed accent color** using standard HSL parameters:
*   **Accent Variants**: The HSL lightness is automatically increased by `0.12` and saturation by `0.05` to create matching `accentLight` styling.
*   **Information Accents**: The `infoBg` and `infoText` colors are computed programmatically from the accent seed.
*   **System Alert Palettes**: Set static danger templates (`dangerBg`, `dangerBorder`, `dangerText`, `dangerText2`) ensuring high contrast and readability on both light and dark systems.

```dart
// Theme swatches available to the user in the settings screen:
const accentSwatches = [
  Color(0xFF0097DD), // Cool Blue (Default)
  Color(0xFF10A37F), // Emerald Green
  Color(0xFFCC785C), // Warm Rust
  Color(0xFF615CED), // Royal Purple
  Color(0xFFFA520F), // Neon Orange
  Color(0xFF2C2C2C), // Classic Charcoal
];
```

### 2. Typography Token Sets (`AppText`)
Text elements utilize **Ubuntu** and **Ubuntu Mono** (for source codes/keys) imported via Google Fonts:
*   `AppText.body(...)`: 14–15px body copy with `1.5` leading.
*   `AppText.medium(...)`: 16–22px medium weights (`FontWeight.w500`) for headers, settings rows, and action items.
*   `AppText.muted(...)`: 13px placeholder strings.
*   `AppText.mono(...)`: 12–13px monospaced blocks.

---

## 🗄️ Domain Data Models & Storage Strategies (`lib/data/`)

| Model Class | Persistent Storage Location | Description |
| :--- | :--- | :--- |
| **`ApiKey`** | `FlutterSecureStorage` (`apikey:<UUID>`) | Platform-level encrypted key string. Associated metadata (slug, label, status) stored in Shared Preferences under `apikey_meta_v1`. |
| **`Chat`** | `SharedPreferences` (`chats_v1`) | Holds unique chat ID, custom title, pinned status, creation/update timestamps, and the selected Model ID. |
| **`Message`** | `SharedPreferences` (inside Chat list) | Unique ID, message role (`user`, `assistant`, `error`), text contents, and timestamp. |
| **`AppSettings`** | `SharedPreferences` (`app_settings_v1`) | Theme mode, seed accent color index, custom text scaler (1.0–1.5), active models checklist, default model ID, and global system prompt template. |

---

## ⚡ SSE Stream Adapter Architecture (`lib/data/adapters.dart`)

To support multiple providers under a single interface, BYOK abstracts LLM interactions behind a unified adapter interface:

```dart
abstract class ChatAdapter {
  Stream<ChatChunk> stream(ChatRequest req);
  Future<bool> testKey(String apiKey, String baseUrl);
  Future<List<FetchedModel>> fetchModels(String apiKey, String baseUrl);
}
```

### Implemented Adapters:
1.  **`OpenAIAdapter`**: Communicates with any OpenAI-compatible `/v1/chat/completions` endpoint. Decodes Server-Sent Events (SSE) structured as `data: {...}` and extracts choices -> delta -> content.
2.  **`AnthropicAdapter`**: Accesses Anthropic API `/v1/messages` with specialized SSE structures (`content_block_delta` and `message_stop`).
3.  **`GeminiAdapter`**: Directly accesses Google's REST streaming API (`streamGenerateContent`) over SSE format using custom credentials routing.

*The unified `AdapterFactory.forProvider(ChatProvider p)` returns the correct adapter based on the provider metadata loaded from `providers.json`.*

---

## 📂 Core Feature Walkthroughs

### 💬 Chat Experience Features
*   **Anchor List Scroll**: Messages are structured in a custom dual-sliver list. Old historical messages grow upwards, while new messages load downward from the *active user query* anchor, ensuring smooth scrolling during streaming.
*   **Composer Formatting Bar**: A scrollable toolbar at the bottom inserts rich markdown tags (Bold, Italic, Strikethrough, Code Blocks, Inline Code, Headings, Lists, Blockquotes, Links) around the current text selection.
*   **Interactive Error Cards**: Displays custom, themed boxes on HTTP failures (like rate limits/429s) offering swift, one-tap actions for `↻ Retry` or `Switch model`.
*   **Code Block Header**: Inside parsed markdown streams, code blocks are caught by a custom element builder and wrapped in a sticky bar containing a copy-to-clipboard button.

---

## 🛠️ Verification & Build Instructions

### Verification Checks
*   **Static Code Analysis**: Run `flutter analyze` inside the workspace directory.
*   **Testing**: Check the initial app setup and dependency initialization using `flutter test`.

### Signing & Build Release
BYOK release packaging parses `android/key.properties` for local release signing:
```properties
storeFile=/absolute/path/to/keystore.jks
storePassword=<password>
keyAlias=<alias>
keyPassword=<password>
```
*Never commit key.properties to git repositories.*

**Build Targets**:
*   Android APK: `flutter build apk --release`
*   Android App Bundle: `flutter build appbundle --release`
*   iOS IPA Bundle: `flutter build ipa --release`
