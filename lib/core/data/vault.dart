import 'dart:convert';
import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

typedef Data = Map<String, dynamic>;
String nonce([int count = 18]) {
  final rng = Random.secure();
  return base64UrlEncode(List.generate(count, (_) => rng.nextInt(256)));
}

abstract interface class Vault {
  Future<Data?> read(String key);
  Future<void> write(String key, Data? value);
}

class DeviceVault implements Vault {
  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  @override
  Future<Data?> read(String key) async {
    final raw = await _storage.read(key: key);
    return raw == null ? null : jsonDecode(raw) as Data;
  }

  @override
  Future<void> write(String key, Data? value) => value == null
      ? _storage.delete(key: key)
      : _storage.write(key: key, value: jsonEncode(value));
}
