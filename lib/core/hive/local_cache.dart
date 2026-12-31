import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import '../logger/app_logger.dart';
import '../storage/cache_key_store.dart';

/// Une donnée du cache avec la date à laquelle elle a été enregistrée.
class CachedValue<T> {
  const CachedValue(this.data, this.savedAt);

  final T data;
  final DateTime savedAt;
}

/// Cache local chiffré (Hive) : permet d'afficher le dernier solde, l'historique, les
/// notifications… quand le téléphone n'a pas de réseau.
///
/// - Les données sont du JSON, rangées par utilisateur (`uid:clé`).
/// - Le fichier est chiffré (AES) avec une clé gardée dans le coffre sécurisé d'Android.
/// - Le PIN n'est jamais stocké ici, ni nulle part dans l'app.
/// - Le cache n'est qu'une copie à lire : le serveur reste seul juge du solde et des plafonds.
class LocalCache {
  LocalCache(this._keyStore, {this.boxName = 'two_w_cache'});

  final CacheKeyStore _keyStore;
  final String boxName;

  Box<String>? _box;

  Box<String> get _opened {
    final box = _box;
    if (box == null || !box.isOpen) {
      throw StateError('LocalCache.init() doit être appelé avant utilisation.');
    }
    return box;
  }

  /// Ouvre le cache. `Hive.initFlutter()` (ou `Hive.init`) doit déjà avoir été appelé.
  Future<void> init() async {
    final cipher = HiveAesCipher(await _keyStore.loadOrCreateKey());
    try {
      _box = await Hive.openBox<String>(boxName, encryptionCipher: cipher);
    } catch (error, stackTrace) {
      // Clé perdue ou fichier abîmé : ce n'est qu'un cache, on repart de zéro.
      AppLogger.e('Cache local illisible, il est recréé', error, stackTrace);
      await Hive.deleteBoxFromDisk(boxName);
      _box = await Hive.openBox<String>(boxName, encryptionCipher: cipher);
    }
  }

  Future<void> putJson(String uid, String key, Object json) {
    final entry = jsonEncode({
      'savedAt': DateTime.now().toUtc().toIso8601String(),
      'data': json,
    });
    return _opened.put(_id(uid, key), entry);
  }

  /// Lit une valeur. Renvoie `null` si elle n'existe pas ou si elle est illisible.
  CachedValue<Object?>? getJson(String uid, String key) {
    final raw = _opened.get(_id(uid, key));
    if (raw == null) return null;

    try {
      final entry = jsonDecode(raw) as Map<String, dynamic>;
      return CachedValue(
        entry['data'],
        DateTime.parse(entry['savedAt'] as String),
      );
    } catch (error) {
      AppLogger.w('Entrée du cache illisible ($key), ignorée');
      return null;
    }
  }

  CachedValue<Map<String, dynamic>>? getMap(String uid, String key) {
    final value = getJson(uid, key);
    final data = value?.data;
    if (value == null || data is! Map) return null;
    return CachedValue(Map<String, dynamic>.from(data), value.savedAt);
  }

  CachedValue<List<Map<String, dynamic>>>? getMapList(String uid, String key) {
    final value = getJson(uid, key);
    final data = value?.data;
    if (value == null || data is! List) return null;
    return CachedValue(
      data
          .whereType<Map<dynamic, dynamic>>()
          .map(Map<String, dynamic>.from)
          .toList(),
      value.savedAt,
    );
  }

  Future<void> remove(String uid, String key) => _opened.delete(_id(uid, key));

  /// Vide tout le cache : à la déconnexion, pour ne rien laisser d'un compte sur le téléphone.
  Future<void> clear() => _opened.clear();

  Future<void> close() async => _box?.close();

  String _id(String uid, String key) => '$uid:$key';
}
