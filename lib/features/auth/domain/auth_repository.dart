import 'account.dart';

enum AuthIssue { duplicate, credentials, expired, invalid, storage, unknown }

abstract interface class AuthRepository {
  Future<Session?> restore();
  Future<Session> login(String email, String password);
  Future<Session> register(String name, String email, String password);
  Future<Session> social(LoginMethod method);
  Future<String> challenge(String email);
  Future<void> reset(String email, String code, String password);
  Future<void> logout();
}

bool validEmail(String email) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(email.trim());
int strength(String p) => [
  p.length >= 8,
  p.length >= 12,
  RegExp('[0-9]').hasMatch(p),
  RegExp('[a-zа-яәіңғүұқөһ]', caseSensitive: false).hasMatch(p),
  RegExp(r'[^a-zA-Zа-яА-Я0-9\s]').hasMatch(p),
].where((v) => v).length;
bool validPassword(String p) =>
    p.length >= 8 &&
    p.length <= 128 &&
    RegExp('[0-9]').hasMatch(p) &&
    RegExp('[a-zа-яәіңғүұқөһ]', caseSensitive: false).hasMatch(p);
