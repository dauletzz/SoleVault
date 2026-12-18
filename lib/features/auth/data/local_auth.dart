import 'dart:math';
import 'package:flutter/services.dart';
import '../../../core/data/vault.dart';
import '../domain/auth_repository.dart';
import '../domain/account.dart';

class LocalAuth implements AuthRepository {
  final Vault vault;
  final Future<String> Function(String, String) derive;
  LocalAuth(this.vault, {this.derive = _native});
  static Future<String> _native(String p, String salt) async =>
      (await const MethodChannel(
        'solevault/device',
      ).invokeMethod<String>('derive', {'password': p, 'salt': salt}))!;
  String _key(String email) => 'mail.${email.trim().toLowerCase()}';
  Future<void> _wait() =>
      Future<void>.delayed(const Duration(milliseconds: 360));
  Session _decode(Data m) => Session(
    account: Account(
      id: m['id'],
      displayName: m['name'],
      email: m['email'],
      method: LoginMethod.values.byName(m['method']),
    ),
    issuedAt: DateTime.parse(m['at']),
    expiresAt: DateTime.parse(m['until']),
  );
  Future<Session> _start(Data user, LoginMethod method) async {
    final now = DateTime.now().toUtc();
    final record = {
      'id': user['id'],
      'name': user['name'],
      'email': user['email'],
      'method': method.name,
      'at': now.toIso8601String(),
      'until': now.add(const Duration(days: 30)).toIso8601String(),
    };
    await vault.write('session', record);
    return _decode(record);
  }

  @override
  Future<Session?> restore() async {
    final data = await vault.read('session');
    if (data == null) return null;
    final s = _decode(data);
    if (!s.validAt(DateTime.now())) {
      await logout();
      return null;
    }
    return s;
  }

  @override
  Future<Session> register(String name, String email, String password) async {
    await _wait();
    if (name.trim().length < 2 ||
        !validEmail(email) ||
        !validPassword(password)) {
      throw AuthIssue.invalid;
    }
    if (await vault.read(_key(email)) != null) throw AuthIssue.duplicate;
    final salt = nonce();
    final user = {
      'id': nonce(),
      'email': email.trim().toLowerCase(),
      'name': name.trim(),
      'salt': salt,
      'hash': await derive(password, salt),
    };
    await vault.write(_key(email), user);
    return _start(user, LoginMethod.email);
  }

  @override
  Future<Session> login(String email, String password) async {
    await _wait();
    final user = await vault.read(_key(email));
    final hash = await derive(password, user?['salt'] ?? nonce());
    if (user == null || user['hash'] != hash) throw AuthIssue.credentials;
    return _start(user, LoginMethod.email);
  }

  @override
  Future<Session> social(LoginMethod method) async {
    await _wait();
    if (method == LoginMethod.email) throw AuthIssue.invalid;
    final id = method.name;
    return _start({
      'id': 'mock-$id',
      'name': switch (method) {
        LoginMethod.google => 'Alex Google',
        LoginMethod.apple => 'Sam Apple',
        _ => 'Guest',
      },
      'email': method == LoginMethod.guest ? null : '$id@example.test',
    }, method);
  }

  ({String email, String pin, DateTime expires})? _challenge;
  @override
  Future<String> challenge(String email) async {
    await _wait();
    if (await vault.read(_key(email)) == null) throw AuthIssue.unknown;
    final pin = (100000 + Random.secure().nextInt(900000)).toString();
    _challenge = (
      email: _key(email),
      pin: pin,
      expires: DateTime.now().add(const Duration(minutes: 5)),
    );
    return pin;
  }

  @override
  Future<void> reset(String email, String code, String password) async {
    final request = _challenge;
    if (request == null ||
        request.email != _key(email) ||
        request.pin != code ||
        !DateTime.now().isBefore(request.expires)) {
      throw AuthIssue.expired;
    }
    if (!validPassword(password)) throw AuthIssue.invalid;
    final user = await vault.read(_key(email));
    if (user == null) throw AuthIssue.unknown;
    final salt = nonce();
    user['salt'] = salt;
    user['hash'] = await derive(password, salt);
    await vault.write(_key(email), user);
    _challenge = null;
    await logout();
  }

  @override
  Future<void> logout() => vault.write('session', null);
}
