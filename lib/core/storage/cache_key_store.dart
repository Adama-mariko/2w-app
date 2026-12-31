import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Garde la clé de chiffrement du cache local, hors des fichiers de l'app.
abstract class CacheKeyStore {
  /// Renvoie la clé de 32 octets, en la créant au premier appel.
  Future<List<int>> loadOrCreateKey();
}

/// Clé stockée dans le coffre sécurisé d'Android (Keystore).
class SecureCacheKeyStore implements CacheKeyStore {
  SecureCacheKeyStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const String _keyName = 'two_w_cache_key';

  final FlutterSecureStorage _storage;

  @override
  Future<List<int>> loadOrCreateKey() async {
    final existing = await _storage.read(key: _keyName);
    if (existing != null) {
      final bytes = base64Decode(existing);
      if (bytes.length == 32) return bytes;
    }

    final random = Random.secure();
    final key = List<int>.generate(32, (_) => random.nextInt(256));
    await _storage.write(key: _keyName, value: base64Encode(key));
    return key;
  }
}
