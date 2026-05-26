import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

class KeyRepository {
  static const _prefix = 'apikey:';
  static const _metaKey = 'apikey_meta_v1';
  final FlutterSecureStorage _secure = const FlutterSecureStorage();

  Future<List<ApiKey>> list() async {
    final all = await _secure.readAll();
    final prefs = await SharedPreferences.getInstance();
    final metaRaw = prefs.getString(_metaKey);
    final meta = metaRaw == null ? <String, dynamic>{} : jsonDecode(metaRaw) as Map<String, dynamic>;
    final out = <ApiKey>[];
    for (final e in all.entries) {
      if (!e.key.startsWith(_prefix)) continue;
      final id = e.key.substring(_prefix.length);
      final m = (meta[id] as Map?) ?? {};
      out.add(ApiKey(
        id: id,
        providerSlug: (m['providerSlug'] as String?) ?? id,
        key: e.value,
        label: m['label'] as String?,
        status: KeyStatus.values.firstWhere((s) => s.name == (m['status'] ?? 'idle'), orElse: () => KeyStatus.idle),
        baseUrl: m['baseUrl'] as String?,
      ));
    }
    return out;
  }

  Future<ApiKey?> getById(String id) async {
    final v = await _secure.read(key: '$_prefix$id');
    if (v == null) return null;
    final keys = await list();
    return keys.firstWhere((k) => k.id == id, orElse: () => ApiKey(id: id, providerSlug: id, key: v));
  }

  Future<void> save(ApiKey k) async {
    await _secure.write(key: '$_prefix${k.id}', value: k.key);
    final prefs = await SharedPreferences.getInstance();
    final metaRaw = prefs.getString(_metaKey);
    final meta = metaRaw == null ? <String, dynamic>{} : jsonDecode(metaRaw) as Map<String, dynamic>;
    meta[k.id] = {
      'providerSlug': k.providerSlug,
      'label': k.label,
      'status': k.status.name,
      if (k.baseUrl != null) 'baseUrl': k.baseUrl,
    };
    await prefs.setString(_metaKey, jsonEncode(meta));
  }

  Future<void> setStatus(String id, KeyStatus status) async {
    final prefs = await SharedPreferences.getInstance();
    final metaRaw = prefs.getString(_metaKey);
    final meta = metaRaw == null ? <String, dynamic>{} : jsonDecode(metaRaw) as Map<String, dynamic>;
    final m = ((meta[id] as Map?) ?? {}).cast<String, dynamic>();
    m['status'] = status.name;
    meta[id] = m;
    await prefs.setString(_metaKey, jsonEncode(meta));
  }

  Future<void> delete(String id) async {
    await _secure.delete(key: '$_prefix$id');
    final prefs = await SharedPreferences.getInstance();
    final metaRaw = prefs.getString(_metaKey);
    if (metaRaw == null) return;
    final meta = jsonDecode(metaRaw) as Map<String, dynamic>;
    meta.remove(id);
    await prefs.setString(_metaKey, jsonEncode(meta));
  }

  Future<bool> hasAny() async {
    final all = await _secure.readAll();
    return all.keys.any((k) => k.startsWith(_prefix));
  }
}
