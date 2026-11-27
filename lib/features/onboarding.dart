import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/i18n.dart';
import '../core/providers.dart';
import '../core/settings.dart';
import '../core/theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..forward();
  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: LinearGradient(colors: [Brand.navy, Brand.blue], begin: Alignment.topLeft, end: Alignment.bottomRight)),
          child: Center(
            child: AnimatedBuilder(
              animation: _c,
              builder: (c, _) {
                final t = Curves.easeOutBack.transform(_c.value.clamp(0.0, 1.0));
                return Opacity(
                  opacity: _c.value.clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: 0.6 + 0.4 * t,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        width: 112, height: 112,
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(32)),
                        child: const Icon(Icons.monitor_heart_rounded, size: 64, color: Brand.blue),
                      ),
                      const SizedBox(height: 20),
                      const Text('MedSense AI', style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text(context.tr('Your health, organized', 'صحتك، منظمة'), style: const TextStyle(color: Brand.cyan, fontSize: 15)),
                      const SizedBox(height: 28),
                      const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 3, color: Brand.cyan)),
                    ]),
                  ),
                );
              },
            ),
          ),
        ),
      );
}

class OnboardingFlow extends ConsumerStatefulWidget {
  const OnboardingFlow({super.key});
  @override
  ConsumerState<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends ConsumerState<OnboardingFlow> {
  final _pc = PageController();
  int _i = 0;
  bool _consent = false;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    final pages = <Widget>[
      _page(Icons.favorite_rounded, context.tr('Welcome to MedSense AI', 'أهلا بك في MedSense AI'),
          context.tr('Keep your health records, medicines, appointments and lab reports in one private place, and understand them better before you talk to your doctor.',
              'اجمع سجلاتك الصحية وأدويتك ومواعيدك وتحاليلك في مكان واحد خاص، وافهمها أحسن قبل ما تتكلم مع طبيبك.')),
      _page(Icons.psychology_alt_outlined, context.tr('What the assistant can and cannot do', 'إيه اللي المساعد يقدر وما يقدرش يعمله'),
          context.tr('The assistant is a reference tool: it explains common tests and terms from a reviewed list and reads your own saved records. It is not a doctor and not a chat model. It will never diagnose, prescribe, or tell you to change treatment. When it does not know, it says so.',
              'المساعد أداة مرجعية: بيشرح التحاليل والمصطلحات الشائعة من قائمة مراجعة وبيقرا سجلاتك المحفوظة. مش دكتور ومش نموذج محادثة. عمره ما هيشخص ولا يوصف دوا ولا يقولك تغير علاجك. ولو ما يعرفش بيقول.')),
      _page(Icons.lock_outline, context.tr('Your privacy', 'خصوصيتك'),
          context.tr('Your records stay on this phone in a private app database. Only your email and password go to Firebase (Google) so you can sign in. No ads, no analytics, no selling data. You can export or delete everything at any time.',
              'سجلاتك بتفضل على موبايلك في قاعدة بيانات خاصة بالتطبيق. بس الإيميل وكلمة السر بيروحوا لـ Firebase (جوجل) عشان تسجل دخول. مفيش إعلانات ولا تحليلات ولا بيع بيانات. تقدر تصدر أو تمسح كل حاجة في أي وقت.')),
      _settingsPage(s, n),
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(child: PageView(controller: _pc, onPageChanged: (i) => setState(() => _i = i), children: pages)),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < pages.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.all(4), width: i == _i ? 22 : 8, height: 8,
                decoration: BoxDecoration(color: i == _i ? Brand.blue : Colors.grey.shade400, borderRadius: BorderRadius.circular(8)),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _i < pages.length - 1
                    ? () => _pc.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut)
                    : (_consent ? () async {
                        await ref.read(notifierProvider).requestPermission();
                        n.setOnboarded();
                      } : null),
                child: Text(_i < pages.length - 1 ? context.tr('Next', 'التالي') : context.tr('Agree and start', 'أوافق وأبدأ')),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _page(IconData icon, String title, String body) => Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 110, height: 110,
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [Brand.navy, Brand.blue]), borderRadius: BorderRadius.circular(34)),
            child: Icon(icon, size: 56, color: Colors.white),
          ),
          const SizedBox(height: 28),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          SingleChildScrollView(child: Text(body, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, height: 1.5))),
        ]),
      );

  Widget _settingsPage(Settings s, SettingsNotifier n) => SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 12),
          Text(context.tr('Language and accessibility', 'اللغة وإمكانية الوصول'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: const [ButtonSegment(value: 'ar', label: Text('العربية')), ButtonSegment(value: 'en', label: Text('English'))],
            selected: {s.lang},
            onSelectionChanged: (v) => n.setLang(v.first),
          ),
          const SizedBox(height: 12),
          SwitchListTile(value: s.bigText, onChanged: n.setBigText, title: Text(context.tr('Larger text', 'نص أكبر'))),
          ListTile(
            title: Text(context.tr('Theme', 'المظهر')),
            trailing: DropdownButton<ThemeMode>(
              value: s.theme,
              onChanged: (v) => n.setTheme(v!),
              items: [
                DropdownMenuItem(value: ThemeMode.system, child: Text(context.tr('System', 'النظام'))),
                DropdownMenuItem(value: ThemeMode.light, child: Text(context.tr('Light', 'فاتح'))),
                DropdownMenuItem(value: ThemeMode.dark, child: Text(context.tr('Dark', 'داكن'))),
              ],
            ),
          ),
          const Divider(height: 28),
          CheckboxListTile(
            value: _consent,
            onChanged: (v) => setState(() => _consent = v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(context.tr(
                'I understand MedSense AI is educational, does not give medical advice or diagnosis, and I agree to store my health information on this device.',
                'فاهم إن MedSense AI تثقيفي ولا يقدم نصيحة طبية أو تشخيص، وأوافق على حفظ بياناتي الصحية على الجهاز.')),
          ),
        ]),
      );
}
