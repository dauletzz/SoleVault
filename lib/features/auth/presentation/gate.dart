import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../profile/presentation/shop_cubit.dart';
import '../domain/account.dart';
import '../domain/auth_repository.dart';

enum Gate { loading, intro, login, member, broken }

class GateCubit extends Cubit<Gate> {
  final AuthRepository auth;
  final SharedPreferencesAsync prefs;
  final ShopCubit shop;
  final ValueNotifier<int> refresh = ValueNotifier(0);
  Timer? expiry;
  Session? session;
  GateCubit(this.auth, this.prefs, this.shop) : super(Gate.loading);
  void move(Gate value) {
    if (!isClosed) {
      emit(value);
      refresh.value++;
    }
  }

  Future<void> boot() async {
    move(Gate.loading);
    try {
      final results = await Future.wait<Object?>([
        auth.restore(),
        prefs.getBool('intro'),
        Future<void>.delayed(const Duration(milliseconds: 2500)),
      ]);
      if (results.first != null) {
        await accept(results.first as Session);
      } else {
        move(results[1] == true ? Gate.login : Gate.intro);
      }
    } catch (_) {
      move(Gate.broken);
    }
  }

  Future<void> entered() async {
    try {
      await prefs.setBool('intro', true);
      move(Gate.login);
    } catch (_) {
      move(Gate.broken);
    }
  }

  Future<void> accept(Session s) async {
    try {
      await shop.connect(s.account);
    } catch (_) {
      await auth.logout();
      rethrow;
    }
    session = s;
    expiry?.cancel();
    expiry = Timer(s.expiresAt.difference(DateTime.now()), expire);
    move(Gate.member);
  }

  void check() {
    if (session != null && !session!.validAt(DateTime.now())) expire();
  }

  void expire() {
    session = null;
    move(Gate.login);
    shop.disconnect();
    auth.logout().catchError((Object _) {});
  }

  Future<void> logout() async {
    await auth.logout();
    expiry?.cancel();
    session = null;
    move(Gate.login);
    shop.disconnect();
  }

  @override
  Future<void> close() {
    expiry?.cancel();
    refresh.dispose();
    return super.close();
  }
}

String? guard(Gate gate, String path) {
  const open = ['/login', '/register', '/reset'];
  return switch (gate) {
    Gate.loading || Gate.broken => path == '/splash' ? null : '/splash',
    Gate.intro => path == '/intro' ? null : '/intro',
    Gate.login => open.contains(path) ? null : '/login',
    Gate.member =>
      open.contains(path) || path == '/splash' || path == '/intro' ? '/' : null,
  };
}
