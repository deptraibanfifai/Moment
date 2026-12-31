import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/legacy.dart';

import 'platform.dart' as platform;

const demoEnabled = bool.fromEnvironment('DEMO_MODE');
final preferences = ChangeNotifierProvider((ref) => Preferences());

class Preferences extends ChangeNotifier {
  ThemeMode mode = ThemeMode.dark;
  String language = 'vi';
  bool active = false, ready = false;
  final bool demo;
  final SharedPreferencesAsync? storage;
  Preferences({this.demo = demoEnabled, this.storage});
  Future<void> load() async {
    try {
      final m = await storage?.getString('moment.appearance');
      mode = ThemeMode.values.firstWhere(
        (v) => v.name == m,
        orElse: () => ThemeMode.dark,
      );
      language = await storage?.getString('moment.locale') == 'en'
          ? 'en'
          : 'vi';
      active = demo && platform.inSession;
    } catch (_) {
      /* Private browser contexts can disable storage. */
    }
    ready = true;
    notifyListeners();
  }

  Future<void> _write(String key, String value) async {
    notifyListeners();
    try {
      await storage?.setString(key, value);
    } catch (_) {
      /* Keep this tab usable. */
    }
  }

  Future<void> changeTheme(ThemeMode v) {
    mode = v;
    return _write('moment.appearance', v.name);
  }

  Future<void> changeLanguage(String v) {
    language = v;
    return _write('moment.locale', v);
  }

  void session(bool value) {
    if (!demo) return;
    active = value;
    platform.session(value);
    notifyListeners();
  }
}

class Rules {
  static bool email(String? v) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v?.trim() ?? '');
  static bool username(String? v) =>
      RegExp(r'^[a-z0-9_]{3,24}$').hasMatch(v?.trim().toLowerCase() ?? '');
  static bool password(String? v) =>
      v != null &&
      v.length >= 8 &&
      RegExp('[a-zA-Z]').hasMatch(v) &&
      RegExp('[0-9]').hasMatch(v);
}

class CodeChallenge {
  CodeChallenge(this.issued, this.code);
  final DateTime issued;
  final String code;
  int attempts = 0;
  bool used = false;
  int wait(DateTime now) =>
      (60 - now.difference(issued).inSeconds).clamp(0, 60);
  bool expired(DateTime now) => now.difference(issued).inSeconds >= 300;
  bool check(String candidate, DateTime now) {
    if (used || expired(now) || attempts >= 5) return false;
    if (candidate != code) {
      attempts++;
      return false;
    }
    return used = true;
  }
}
