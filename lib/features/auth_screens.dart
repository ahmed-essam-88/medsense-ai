import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/auth.dart';
import '../core/i18n.dart';
import '../core/settings.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

String authError(BuildContext c, Object e) {
  final code = e is AuthFailure ? e.code : 'generic';
  switch (code) {
    case 'invalid_email': return c.tr('That email address is not valid.', 'الإيميل مش صحيح.');
    case 'weak': return c.tr('Password is too weak. Use at least 8 characters with letters and numbers.', 'كلمة السر ضعيفة. استخدم 8 حروف على الأقل بحروف وأرقام.');
    case 'credentials': return c.tr('Wrong email or password.', 'الإيميل أو كلمة السر غلط.');
    case 'exists': return c.tr('An account with this email already exists.', 'فيه حساب بنفس الإيميل بالفعل.');
    case 'many': return c.tr('Too many attempts. Try again later.', 'محاولات كتير. جرب بعدين.');
    case 'offline': return c.tr('No internet connection.', 'مفيش اتصال بالإنترنت.');
    case 'recent': return c.tr('Please sign in again, then retry.', 'سجل دخول تاني وحاول مرة أخرى.');
    default: return c.tr('Something went wrong. Try again.', 'حصلت مشكلة. حاول تاني.');
  }
}

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});
  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _signup = false, _busy = false, _hide = true;
  String? _err;

  Future<void> _go() async {
    final auth = ref.read(authServiceProvider);
    final e = _email.text.trim();
    if (!e.contains('@') || _pass.text.length < 8) {
      setState(() => _err = context.tr('Enter a valid email and a password of at least 8 characters.', 'اكتب إيميل صحيح وكلمة سر 8 حروف على الأقل.'));
      return;
    }
    setState(() { _busy = true; _err = null; });
    try {
      if (_signup) {
        await auth.signUp(e, _pass.text);
      } else {
        await auth.signIn(e, _pass.text);
      }
    } catch (x) {
      if (mounted) setState(() => _err = authError(context, x));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgot() async {
    final ctl = TextEditingController(text: _email.text);
    final ok = await showDialog<bool>(
      context: context,
      builder: (x) => AlertDialog(
        title: Text(context.tr('Reset password', 'استرجاع كلمة السر')),
        content: TextField(controller: ctl, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: context.tr('Email', 'الإيميل'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(x, false), child: Text(context.tr('Cancel', 'إلغاء'))),
          FilledButton(onPressed: () => Navigator.pop(x, true), child: Text(context.tr('Send link', 'ابعت الرابط'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(authServiceProvider).sendReset(ctl.text);
      if (mounted) snack(context, context.tr('If an account exists, a reset link was sent.', 'لو فيه حساب، اتبعت رابط الاسترجاع.'));
    } catch (x) {
      if (mounted) snack(context, authError(context, x));
    }
  }

  @override
  Widget build(BuildContext context) {
    final avail = ref.watch(authServiceProvider).available;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Center(
                  child: Container(
                    width: 84, height: 84,
                    decoration: BoxDecoration(gradient: const LinearGradient(colors: [Brand.navy, Brand.blue]), borderRadius: BorderRadius.circular(26)),
                    child: const Icon(Icons.monitor_heart_rounded, size: 46, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 16),
                Text(_signup ? context.tr('Create account', 'إنشاء حساب') : context.tr('Sign in', 'تسجيل الدخول'),
                    textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                const SizedBox(height: 20),
                if (!avail)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: FlagChip('watch', context.tr('Sign-in is unavailable in this build (cloud login is not configured). You can still use guest mode.', 'تسجيل الدخول غير متاح في النسخة دي. تقدر تستخدم وضع الضيف.')),
                  ),
                TextField(controller: _email, keyboardType: TextInputType.emailAddress, autofillHints: const [AutofillHints.email],
                    decoration: InputDecoration(labelText: context.tr('Email', 'الإيميل'), prefixIcon: const Icon(Icons.mail_outline))),
                const SizedBox(height: 12),
                TextField(
                  controller: _pass, obscureText: _hide, autofillHints: const [AutofillHints.password],
                  decoration: InputDecoration(
                    labelText: context.tr('Password', 'كلمة السر'), prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(icon: Icon(_hide ? Icons.visibility_off : Icons.visibility), onPressed: () => setState(() => _hide = !_hide)),
                  ),
                ),
                if (_err != null) Padding(padding: const EdgeInsets.only(top: 12), child: FlagChip('urgent', _err!)),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: (_busy || !avail) ? null : _go,
                  child: _busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                      : Text(_signup ? context.tr('Create account', 'إنشاء حساب') : context.tr('Sign in', 'دخول')),
                ),
                if (!_signup) TextButton(onPressed: avail ? _forgot : null, child: Text(context.tr('Forgot password?', 'نسيت كلمة السر؟'))),
                TextButton(
                  onPressed: () => setState(() { _signup = !_signup; _err = null; }),
                  child: Text(_signup ? context.tr('I already have an account', 'عندي حساب بالفعل') : context.tr('Create a new account', 'إنشاء حساب جديد')),
                ),
                const Divider(height: 28),
                OutlinedButton.icon(
                  onPressed: () => ref.read(settingsProvider.notifier).setGuest(true),
                  icon: const Icon(Icons.school_outlined),
                  label: Text(context.tr('Continue as guest (education only)', 'متابعة كضيف (تثقيف فقط)')),
                ),
                const SizedBox(height: 12),
                Text(context.tr('Guest mode has the assistant, test guide and calculators. Saving records needs an account.', 'وضع الضيف فيه المساعد ودليل التحاليل والحاسبات. حفظ السجلات يحتاج حساب.'),
                    textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Banner shown when the email is not verified yet.
class VerifyBanner extends ConsumerWidget {
  const VerifyBanner({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = ref.watch(authProvider);
    if (u == null || u.verified) return const SizedBox.shrink();
    final auth = ref.read(authServiceProvider);
    return Card(
      color: Brand.warn.withValues(alpha: 0.12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr('Verify your email', 'فعّل الإيميل'), style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(context.tr('We sent a link to ${u.email}. Open it, then tap Check.', 'بعتنا رابط على ${u.email}. افتحه وبعدها دوس تحقق.'), style: const TextStyle(fontSize: 13)),
          Row(children: [
            TextButton(
              onPressed: () async {
                try { await auth.resendVerification(); if (context.mounted) snack(context, context.tr('Sent again.', 'اتبعت تاني.')); }
                catch (x) { if (context.mounted) snack(context, authError(context, x)); }
              },
              child: Text(context.tr('Resend', 'إعادة إرسال')),
            ),
            TextButton(onPressed: () => auth.refresh(), child: Text(context.tr('Check', 'تحقق'))),
          ]),
        ]),
      ),
    );
  }
}
