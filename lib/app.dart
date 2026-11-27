import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:local_auth/local_auth.dart';
import 'core/auth.dart';
import 'core/i18n.dart';
import 'core/settings.dart';
import 'core/theme.dart';
import 'data/db.dart';
import 'features/auth_screens.dart';
import 'features/home.dart';
import 'features/onboarding.dart';

class MedSenseApp extends ConsumerWidget {
  const MedSenseApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    return MaterialApp(
      title: 'MedSense AI',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: s.theme,
      locale: Locale(s.lang),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(s.bigText ? 1.25 : 1.0)),
        child: child!,
      ),
      home: const Root(),
    );
  }
}

/// Splash -> onboarding -> auth -> (app lock) -> home.
class Root extends ConsumerStatefulWidget {
  const Root({super.key});
  @override
  ConsumerState<Root> createState() => _RootState();
}

class _RootState extends ConsumerState<Root> {
  bool _splash = true;
  bool _unlocked = false;
  String? _dbUid;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _splash = false);
    });
  }

  Future<void> _ensureDb(String? uid) async {
    if (uid == _dbUid && ref.read(dbProvider) != null) return;
    _dbUid = uid;
    final old = ref.read(dbProvider);
    if (uid == null) {
      ref.read(dbProvider.notifier).set(null);
      await old?.d.close();
      return;
    }
    final db = await Db.open(uid);
    if (!mounted || _dbUid != uid) return;
    ref.read(dbProvider.notifier).set(db);
    await old?.d.close();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final u = ref.watch(authProvider);
    if (_splash) return const SplashScreen();
    if (!s.onboarded) return const OnboardingFlow();
    if (u == null && !s.guest) return const AuthScreen();
    if (s.appLock && !_unlocked && u != null) {
      return LockScreen(onUnlocked: () => setState(() => _unlocked = true));
    }
    final want = u?.uid ?? 'guest';
    if (ref.watch(dbProvider) == null || _dbUid != want) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _ensureDb(want));
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return const HomeShell();
  }
}

class LockScreen extends StatefulWidget {
  final VoidCallback onUnlocked;
  const LockScreen({super.key, required this.onUnlocked});
  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String? err;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _try());
  }

  Future<void> _try() async {
    try {
      final la = LocalAuthentication();
      if (!await la.isDeviceSupported()) { widget.onUnlocked(); return; }
      final ok = await la.authenticate(
        localizedReason: context.tr('Unlock MedSense AI', 'افتح MedSense AI'),
      );
      if (ok) { widget.onUnlocked(); } else { setState(() => err = 'x'); }
    } catch (_) {
      setState(() => err = 'x');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.lock_outline, size: 64, color: Brand.blue),
            const SizedBox(height: 12),
            Text(context.tr('MedSense AI is locked', 'MedSense AI مقفول'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            FilledButton(onPressed: _try, child: Text(context.tr('Unlock', 'فتح'))),
          ]),
        ),
      );
}
