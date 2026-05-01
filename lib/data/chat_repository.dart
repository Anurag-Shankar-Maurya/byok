import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

class ChatRepository {
  static const _key = 'chats_v1';

  Future<List<Chat>> list() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    final l = jsonDecode(raw) as List;
    return l.map((e) => Chat.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> _saveAll(List<Chat> chats) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(chats.map((c) => c.toJson()).toList()));
  }

  Future<void> upsert(Chat chat) async {
    final all = await list();
    final i = all.indexWhere((c) => c.id == chat.id);
    chat.updatedAt = DateTime.now();
    if (i == -1) {
      all.insert(0, chat);
    } else {
      all[i] = chat;
    }
    await _saveAll(all);
  }

  Future<void> delete(String id) async {
    final all = await list();
    all.removeWhere((c) => c.id == id);
    await _saveAll(all);
  }

  Future<void> togglePin(String id) async {
    final all = await list();
    final i = all.indexWhere((c) => c.id == id);
    if (i != -1) {
      all[i].pinned = !all[i].pinned;
      await _saveAll(all);
    }
  }

  Future<void> rename(String id, String title) async {
    final all = await list();
    final i = all.indexWhere((c) => c.id == id);
    if (i != -1) {
      all[i].title = title;
      await _saveAll(all);
    }
  }
}
