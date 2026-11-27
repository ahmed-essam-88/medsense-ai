import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app.dart';
import 'core/auth.dart';
import 'core/providers.dart';
import 'core/settings.dart';
import 'data/notifier.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final n = Notifier2();
  try { await n.init(); } catch (_) {}
  final auth = AuthService()..lang = prefs.getString('lang') ?? 'ar';
  await auth.init();
  runApp(ProviderScope(
    overrides: [
      prefsProvider.overrideWithValue(prefs),
      authServiceProvider.overrideWithValue(auth),
      notifierProvider.overrideWithValue(n),
    ],
    child: const MedSenseApp(),
  ));
}
