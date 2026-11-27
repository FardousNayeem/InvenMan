import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Credentials that must never reach the database or a backup file. Backed by
/// Android Keystore, Windows Credential Manager or libsecret on Linux.
abstract class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String? value);

  static const String smtpPasswordKey = 'smtp_password';

  /// Replaced in tests with [MemorySecretStore].
  static SecretStore instance = const OsSecretStore();
}

class OsSecretStore implements SecretStore {
  const OsSecretStore();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  /// A value restored by Android backup cannot be decrypted, because the
  /// keystore key does not travel with it. It is deleted and read as unset.
  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      try {
        await _storage.delete(key: key);
      } catch (_) {}
      return null;
    }
  }

  @override
  Future<void> write(String key, String? value) {
    if (value == null || value.isEmpty) return _storage.delete(key: key);
    return _storage.write(key: key, value: value);
  }
}

class MemorySecretStore implements SecretStore {
  final Map<String, String> _values = {};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String? value) async {
    if (value == null || value.isEmpty) {
      _values.remove(key);
    } else {
      _values[key] = value;
    }
  }
}
