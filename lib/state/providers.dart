import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../data/models.dart';
import '../data/provider_catalog.dart';
import '../data/key_repository.dart';
import '../data/chat_repository.dart';
import '../data/settings_repository.dart';

final keyRepoProvider = Provider((_) => KeyRepository());
final chatRepoProvider = Provider((_) => ChatRepository());
final settingsRepoProvider = Provider((_) => SettingsRepository());

final providerCatalogProvider = FutureProvider<ProviderCatalog>((_) => ProviderCatalog.load());

final keysProvider = AsyncNotifierProvider<KeysNotifier, List<ApiKey>>(KeysNotifier.new);

class KeysNotifier extends AsyncNotifier<List<ApiKey>> {
  @override
  Future<List<ApiKey>> build() async => ref.read(keyRepoProvider).list();

  Future<void> save(ApiKey k) async {
    await ref.read(keyRepoProvider).save(k);
    state = AsyncData(await ref.read(keyRepoProvider).list());
  }

  Future<void> delete(String id) async {
    await ref.read(keyRepoProvider).delete(id);
    state = AsyncData(await ref.read(keyRepoProvider).list());
  }

  Future<void> setStatus(String id, KeyStatus s) async {
    await ref.read(keyRepoProvider).setStatus(id, s);
    state = AsyncData(await ref.read(keyRepoProvider).list());
  }

  Future<List<ApiKey>> refresh() async {
    state = const AsyncValue.loading();
    final keys = await ref.read(keyRepoProvider).list();
    state = AsyncValue.data(keys);
    return keys;
  }
}

final chatsProvider = AsyncNotifierProvider<ChatsNotifier, List<Chat>>(ChatsNotifier.new);

class ChatsNotifier extends AsyncNotifier<List<Chat>> {
  @override
  Future<List<Chat>> build() async => ref.read(chatRepoProvider).list();

  Future<Chat> create(String modelId, {String title = 'New chat'}) async {
    final c = Chat(id: const Uuid().v4(), title: title, modelId: modelId);
    await ref.read(chatRepoProvider).upsert(c);
    state = AsyncData(await ref.read(chatRepoProvider).list());
    return c;
  }

  Future<void> upsert(Chat c) async {
    await ref.read(chatRepoProvider).upsert(c);
    state = AsyncData(await ref.read(chatRepoProvider).list());
  }

  Future<void> delete(String id) async {
    await ref.read(chatRepoProvider).delete(id);
    state = AsyncData(await ref.read(chatRepoProvider).list());
  }

  Future<void> togglePin(String id) async {
    await ref.read(chatRepoProvider).togglePin(id);
    state = AsyncData(await ref.read(chatRepoProvider).list());
  }

  Future<void> rename(String id, String title) async {
    await ref.read(chatRepoProvider).rename(id, title);
    state = AsyncData(await ref.read(chatRepoProvider).list());
  }
}

final settingsProvider = AsyncNotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

class SettingsNotifier extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() async => ref.read(settingsRepoProvider).load(DefaultModels.initial());

  Future<void> save(AppSettings s) async {
    await ref.read(settingsRepoProvider).save(s);
    state = AsyncData(s);
  }
}

// Accent color presets for Appearance screen
const accentSwatches = [
  Color(0xFF0097DD),
  Color(0xFF10A37F),
  Color(0xFFCC785C),
  Color(0xFF615CED),
  Color(0xFFFA520F),
  Color(0xFF2C2C2C),
];

final accentColorProvider = Provider<Color>((ref) {
  final s = ref.watch(settingsProvider).asData?.value;
  return accentSwatches[s?.accentIndex ?? 0];
});
