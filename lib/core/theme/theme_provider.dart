import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

enum AppThemeMode { light, dark, sepia, midnight, pastel, hacker }

class ThemeNotifier extends Notifier<AppThemeMode> {
  @override
  AppThemeMode build() {
    final box = Hive.box<String>('settings');
    final saved = box.get('themeMode', defaultValue: 'light');
    return AppThemeMode.values.firstWhere(
      (e) => e.name == saved,
      orElse: () => AppThemeMode.light,
    );
  }

  void setTheme(AppThemeMode mode) {
    state = mode;
    Hive.box<String>('settings').put('themeMode', mode.name);
  }
}

final themeProvider = NotifierProvider<ThemeNotifier, AppThemeMode>(ThemeNotifier.new);
