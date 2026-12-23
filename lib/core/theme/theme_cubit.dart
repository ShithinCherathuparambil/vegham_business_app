import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';

/// Manages persisted [ThemeMode] (defaults to [ThemeMode.light]).
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit() : super(ThemeMode.light);

  static const _boxName = 'vegham_settings';
  static const _key = 'theme_mode';

  Future<void> load() async {
    final box = await Hive.openBox<String>(_boxName);
    final saved = box.get(_key);
    emit(switch (saved) {
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.light,
    });
  }

  Future<void> setTheme(ThemeMode mode) async {
    emit(mode);
    final box = await Hive.openBox<String>(_boxName);
    final value = switch (mode) {
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
      ThemeMode.light => 'light',
    };
    await box.put(_key, value);
  }
}
