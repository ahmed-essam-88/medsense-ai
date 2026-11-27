import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Settings {
  final String lang; // 'ar' | 'en'
  final ThemeMode theme;
  final bool onboarded;
  final bool guest;
  final bool bigText;
  final bool appLock;
  const Settings({
    this.lang = 'ar',
    this.theme = ThemeMode.system,
    this.onboarded = false,
    this.guest = false,
    this.bigText = false,
    this.appLock = false,
  });
  Settings copy({String? lang, ThemeMode? theme, bool? onboarded, bool? guest, bool? bigText, bool? appLock}) =>
      Settings(
        lang: lang ?? this.lang,
        theme: theme ?? this.theme,
        onboarded: onboarded ?? this.onboarded,
        guest: guest ?? this.guest,
        bigText: bigText ?? this.bigText,
        appLock: appLock ?? this.appLock,
      );
}

final prefsProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError());

class SettingsNotifier extends Notifier<Settings> {
  @override
  Settings build() {
    final p = ref.read(prefsProvider);
    return Settings(
      lang: p.getString('lang') ?? 'ar',
      theme: ThemeMode.values[p.getInt('theme') ?? 0],
      onboarded: p.getBool('onboarded') ?? false,
      guest: false,
      bigText: p.getBool('bigText') ?? false,
      appLock: p.getBool('appLock') ?? false,
    );
  }

  SharedPreferences get _p => ref.read(prefsProvider);
  void setLang(String v) { _p.setString('lang', v); state = state.copy(lang: v); }
  void setTheme(ThemeMode m) { _p.setInt('theme', m.index); state = state.copy(theme: m); }
  void setOnboarded() { _p.setBool('onboarded', true); state = state.copy(onboarded: true); }
  void setBigText(bool v) { _p.setBool('bigText', v); state = state.copy(bigText: v); }
  void setAppLock(bool v) { _p.setBool('appLock', v); state = state.copy(appLock: v); }
  void setGuest(bool v) { state = state.copy(guest: v); }
}

final settingsProvider = NotifierProvider<SettingsNotifier, Settings>(SettingsNotifier.new);
