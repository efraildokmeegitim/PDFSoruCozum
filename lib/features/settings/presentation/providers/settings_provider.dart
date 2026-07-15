import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

class SettingsState {
  final String? geminiApiKey;

  SettingsState({this.geminiApiKey});

  SettingsState copyWith({String? geminiApiKey}) {
    return SettingsState(
      geminiApiKey: geminiApiKey ?? this.geminiApiKey,
    );
  }
}

class SettingsNotifier extends Notifier<SettingsState> {
  late Box<String> _box;

  @override
  SettingsState build() {
    _box = Hive.box<String>('settings');
    return SettingsState(geminiApiKey: _box.get('geminiApiKey'));
  }

  Future<void> setGeminiApiKey(String key) async {
    await _box.put('geminiApiKey', key);
    state = state.copyWith(geminiApiKey: key);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, SettingsState>(() {
  return SettingsNotifier();
});
