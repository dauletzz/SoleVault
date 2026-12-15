import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppearanceCubit extends Cubit<ThemeMode> {
  final SharedPreferencesAsync prefs;
  Future<void> _writes = Future.value();
  static const key = 'vault.appearance.v1';
  AppearanceCubit._(this.prefs, super.initialState);
  static Future<AppearanceCubit> restore(SharedPreferencesAsync prefs) async {
    try {
      final name = await prefs.getString(key);
      return AppearanceCubit._(
        prefs,
        ThemeMode.values.where((mode) => mode.name == name).firstOrNull ??
            ThemeMode.dark,
      );
    } catch (e) {
      debugPrint('Не удалось прочитать настройку темы: $e');
      return AppearanceCubit._(prefs, ThemeMode.dark);
    }
  }

  Future<bool> setMode(ThemeMode mode) {
    emit(mode);
    final write = _writes.then((_) => prefs.setString(key, mode.name));
    _writes = write.catchError((Object error) {
      debugPrint('Не удалось записать тему: $error');
    });
    return write.then((_) => true, onError: (_) => false);
  }
}
