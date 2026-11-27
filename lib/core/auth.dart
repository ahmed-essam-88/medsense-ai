import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AuthUser {
  final String uid;
  final String email;
  final bool verified;
  const AuthUser(this.uid, this.email, this.verified);
}

class AuthFailure implements Exception {
  final String code;
  const AuthFailure(this.code);
}

/// Firebase email/password auth. Keys come from --dart-define (CI secrets).
class AuthService {
  bool available = false;
  String lang = 'ar';
  Future<void> _lang() async { try { await fb.FirebaseAuth.instance.setLanguageCode(lang); } catch (_) {} }

  Future<void> init() async {
    const key = String.fromEnvironment('FB_API_KEY');
    const appId = String.fromEnvironment('FB_APP_ID');
    const project = String.fromEnvironment('FB_PROJECT_ID');
    const sender = String.fromEnvironment('FB_SENDER_ID');
    if (key.isEmpty || appId.isEmpty || project.isEmpty) return;
    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(apiKey: key, appId: appId, projectId: project, messagingSenderId: sender),
      ).timeout(const Duration(seconds: 8));
      available = true;
    } catch (_) {
      available = false;
    }
  }

  fb.FirebaseAuth get _a => fb.FirebaseAuth.instance;
  AuthUser? _map(fb.User? u) => u == null ? null : AuthUser(u.uid, u.email ?? '', u.emailVerified);
  AuthUser? get current => available ? _map(_a.currentUser) : null;
  Stream<AuthUser?> get changes => available ? _a.userChanges().map(_map) : const Stream.empty();

  Never _fail(fb.FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email': throw const AuthFailure('invalid_email');
      case 'weak-password': throw const AuthFailure('weak');
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'user-disabled': throw const AuthFailure('credentials');
      case 'email-already-in-use': throw const AuthFailure('exists');
      case 'too-many-requests': throw const AuthFailure('many');
      case 'network-request-failed': throw const AuthFailure('offline');
      case 'requires-recent-login': throw const AuthFailure('recent');
      default: throw const AuthFailure('generic');
    }
  }

  Future<void> signIn(String e, String p) async {
    try { await _a.signInWithEmailAndPassword(email: e.trim(), password: p); } on fb.FirebaseAuthException catch (x) { _fail(x); }
  }

  Future<void> signUp(String e, String p) async {
    try {
      await _lang();
      final c = await _a.createUserWithEmailAndPassword(email: e.trim(), password: p);
      await c.user?.sendEmailVerification();
    } on fb.FirebaseAuthException catch (x) { _fail(x); }
  }

  Future<void> signOut() => _a.signOut();

  Future<void> sendReset(String e) async {
    await _lang();
    try { await _a.sendPasswordResetEmail(email: e.trim()); } on fb.FirebaseAuthException catch (x) {
      if (x.code == 'invalid-email' || x.code == 'network-request-failed') _fail(x);
    }
  }

  Future<void> resendVerification() async {
    await _lang();
    try { await _a.currentUser?.sendEmailVerification(); } on fb.FirebaseAuthException catch (x) { _fail(x); }
  }

  Future<void> refresh() async { await _a.currentUser?.reload(); }

  Future<void> deleteAccount(String password) async {
    try {
      final u = _a.currentUser;
      if (u == null) return;
      final cred = fb.EmailAuthProvider.credential(email: u.email ?? '', password: password);
      await u.reauthenticateWithCredential(cred);
      await u.delete();
    } on fb.FirebaseAuthException catch (x) { _fail(x); }
  }
}

final authServiceProvider = Provider<AuthService>((ref) => throw UnimplementedError());

class AuthNotifier extends Notifier<AuthUser?> {
  StreamSubscription<AuthUser?>? _sub;
  @override
  AuthUser? build() {
    final s = ref.read(authServiceProvider);
    _sub = s.changes.listen((u) => state = u);
    ref.onDispose(() => _sub?.cancel());
    return s.current;
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthUser?>(AuthNotifier.new);
