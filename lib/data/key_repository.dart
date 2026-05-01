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
      final slug = e.key.substring(_prefix.length);
      final m = (meta[slug] as Map?) ?? {};
      out.add(ApiKey(
        providerSlug: slug,
        key: e.value,
        label: m['label'] as String?,
        status: KeyStatus.values.firstWhere((s) => s.name == (m['status'] ?? 'idle'), orElse: () => KeyStatus.idle),
      ));
    }
    return out;
  }

  Future<ApiKey?> get(String slug) async {
    final v = await _secure.read(key: '$_prefix$slug');
    if (v == null) return null;
    final list = await this.list();
    return list.firstWhere((k) => k.providerSlug == slug, orElse: () => ApiKey(providerSlug: slug, key: v));
  }

  Future<void> save(ApiKey k) async {
    await _secure.write(key: '$_prefix${k.providerSlug}', value: k.key);
    final prefs = await SharedPreferences.getInstance();
    final metaRaw = prefs.getString(_metaKey);
    final meta = metaRaw == null ? <String, dynamic>{} : jsonDecode(metaRaw) as Map<String, dynamic>;
    meta[k.providerSlug] = {'label': k.label, 'status': k.status.name};
    await prefs.setString(_metaKey, jsonEncode(meta));
  }

  Future<void> setStatus(String slug, KeyStatus status) async {
    final prefs = await SharedPreferences.getInstance();
    final metaRaw = prefs.getString(_metaKey);
    final meta = metaRaw == null ? <String, dynamic>{} : jsonDecode(metaRaw) as Map<String, dynamic>;
    final m = ((meta[slug] as Map?) ?? {}).cast<String, dynamic>();
    m['status'] = status.name;
    meta[slug] = m;
    await prefs.setString(_metaKey, jsonEncode(meta));
  }

  Future<void> delete(String slug) async {
    await _secure.delete(key: '$_prefix$slug');
    final prefs = await SharedPreferences.getInstance();
    final metaRaw = prefs.getString(_metaKey);
    if (metaRaw == null) return;
    final meta = jsonDecode(metaRaw) as Map<String, dynamic>;
    meta.remove(slug);
    await prefs.setString(_metaKey, jsonEncode(meta));
  }

  Future<bool> hasAny() async {
    final all = await _secure.readAll();
    return all.keys.any((k) => k.startsWith(_prefix));
  }
}
