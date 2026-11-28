import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/auth.dart';
import '../core/i18n.dart';
import '../core/settings.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../data/db.dart';
import '../data/knowledge.dart';
import '../data/pdfgen.dart';
import '../data/rules.dart';
import 'meds.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget tile(IconData i, String t, Widget Function() page) => ListTile(leading: Icon(i), title: Text(t), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page())));
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('More', 'المزيد'))),
      body: ListView(children: [
        tile(Icons.emergency_outlined, context.tr('Emergency info', 'معلومات الطوارئ'), () => const EmergencyScreen()),
        tile(Icons.medication_outlined, context.tr('Medicines', 'الأدوية'), () => const MedsScreen()),
        tile(Icons.event_outlined, context.tr('Appointments', 'المواعيد'), () => const AppointmentsScreen()),
        tile(Icons.picture_as_pdf_outlined, context.tr('Doctor-visit summary (PDF)', 'ملخص زيارة الدكتور (PDF)'), () => const SummaryScreen()),
        tile(Icons.monitor_weight_outlined, context.tr('BMI calculator', 'حاسبة كتلة الجسم'), () => const BmiScreen()),
        tile(Icons.menu_book_outlined, context.tr('Test guide', 'دليل التحاليل'), () => const GuideScreen()),
        tile(Icons.settings_outlined, context.tr('Settings', 'الإعدادات'), () => const SettingsScreen()),
        tile(Icons.privacy_tip_outlined, context.tr('Privacy and data', 'الخصوصية والبيانات'), () => const PrivacyScreen()),
        tile(Icons.info_outline, context.tr('About and limits', 'عن التطبيق وحدوده'), () => const AboutScreen()),
      ]),
    );
  }
}

class EmergencyScreen extends ConsumerStatefulWidget {
  const EmergencyScreen({super.key});
  @override
  ConsumerState<EmergencyScreen> createState() => _EmergencyState();
}

class _EmergencyState extends ConsumerState<EmergencyScreen> {
  final blood = TextEditingController(), allergies = TextEditingController(), conditions = TextEditingController();
  List<Map<String, String>> contacts = [];

  @override
  void initState() {
    super.initState();
    () async {
      final db = ref.read(dbProvider)!;
      blood.text = await db.getKv('em_blood') ?? '';
      allergies.text = await db.getKv('em_allergies') ?? '';
      conditions.text = await db.getKv('em_conditions') ?? '';
      final j = await db.getKv('em_contacts');
      if (j != null) contacts = (jsonDecode(j) as List).map((e) => Map<String, String>.from(e as Map)).toList();
      if (mounted) setState(() {});
    }();
  }

  Future<void> _save() async {
    final db = ref.read(dbProvider)!;
    await db.setKv('em_blood', blood.text);
    await db.setKv('em_allergies', allergies.text);
    await db.setKv('em_conditions', conditions.text);
    await db.setKv('em_contacts', jsonEncode(contacts));
    if (mounted) snack(context, context.tr('Saved', 'اتحفظ'));
  }

  Future<void> _call(String n) async => launchUrl(Uri(scheme: 'tel', path: n));

  Future<void> _addContact() async {
    final n = TextEditingController(), p = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: Text(c.tr('Emergency contact', 'جهة اتصال طوارئ')),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: n, decoration: InputDecoration(labelText: c.tr('Name', 'الاسم'))),
        TextField(controller: p, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: c.tr('Phone', 'التليفون'))),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.tr('Cancel', 'إلغاء'))), FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(c.tr('Add', 'إضافة')))],
    ));
    if (ok == true && p.text.trim().isNotEmpty) { setState(() => contacts.add({'name': n.text.trim(), 'phone': p.text.trim()})); await _save(); }
  }

  @override
  Widget build(BuildContext context) {
    Widget num(String label, String n) => Expanded(child: FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: Brand.bad, padding: const EdgeInsets.symmetric(vertical: 14)), onPressed: () => _call(n), icon: const Icon(Icons.call), label: Column(children: [Text(n, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)), Text(label, style: const TextStyle(fontSize: 11))])));
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Emergency info', 'معلومات الطوارئ'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        FlagChip('urgent', context.tr('If someone is in danger, call now. The app never calls or messages anyone by itself.', 'لو في حد في خطر اتصل فورا. التطبيق مابيتصلش ولا بيبعت لحد بنفسه.')),
        const SizedBox(height: 12),
        Row(children: [num(context.tr('Ambulance', 'إسعاف'), '123'), const SizedBox(width: 8), num(context.tr('Police', 'شرطة'), '122'), const SizedBox(width: 8), num(context.tr('Poison', 'سموم'), '180')]),
        const SizedBox(height: 4),
        Text(context.tr('Numbers are for Egypt. Check them for where you are.', 'الأرقام لمصر. اتأكد منها حسب مكانك.'), style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
        const SizedBox(height: 16),
        TextField(controller: blood, decoration: InputDecoration(labelText: context.tr('Blood type', 'فصيلة الدم'))),
        const SizedBox(height: 10),
        TextField(controller: allergies, maxLines: 2, decoration: InputDecoration(labelText: context.tr('Allergies', 'الحساسية'))),
        const SizedBox(height: 10),
        TextField(controller: conditions, maxLines: 2, decoration: InputDecoration(labelText: context.tr('Medical conditions', 'الحالات المرضية'))),
        const SizedBox(height: 10),
        FilledButton(onPressed: _save, child: Text(context.tr('Save', 'حفظ'))),
        const SizedBox(height: 16),
        Row(children: [Expanded(child: Text(context.tr('Emergency contacts', 'جهات اتصال الطوارئ'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))), IconButton(onPressed: _addContact, icon: const Icon(Icons.add_circle_outline))]),
        for (var i = 0; i < contacts.length; i++)
          Card(child: ListTile(title: Text(contacts[i]['name'] ?? ''), subtitle: Text(contacts[i]['phone'] ?? ''), leading: IconButton(icon: const Icon(Icons.call), onPressed: () => _call(contacts[i]['phone']!)), trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () { setState(() => contacts.removeAt(i)); _save(); }))),
      ]),
    );
  }
}

class SummaryScreen extends ConsumerWidget {
  const SummaryScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Doctor-visit summary', 'ملخص زيارة الدكتور'))),
      body: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(context.tr('Creates a PDF with your latest readings, current medicines, allergies and upcoming appointments, to show your doctor.', 'بيعمل PDF فيه آخر قياساتك وأدويتك الحالية والحساسية ومواعيدك الجاية عشان تورّيه للدكتور.')),
        const SizedBox(height: 16),
        FilledButton.icon(icon: const Icon(Icons.ios_share), label: Text(context.tr('Create and share PDF', 'إنشاء ومشاركة PDF')), onPressed: () => _make(context, ref)),
      ])),
    );
  }

  Future<void> _make(BuildContext c, WidgetRef ref) async {
    final db = ref.read(dbProvider)!;
    final ar = c.isAr;
    final lines = <PdfLine>[
      const PdfLine('MedSense AI', size: 40, bold: true, color: Brand.navy),
      PdfLine(ar ? 'ملخص صحي للزيارة' : 'Health summary for a visit', size: 30, bold: true),
      PdfLine(dateStr(DateTime.now()), size: 20, color: Colors.grey),
      PdfLine(ar ? 'بيانات أدخلها المستخدم. للتثقيف ولا تغني عن الفحص الطبي.' : 'User-entered data. Educational; not a medical assessment.', size: 20, color: Brand.warn),
    ];
    final allergies = await db.getKv('em_allergies'), blood = await db.getKv('em_blood'), cond = await db.getKv('em_conditions');
    lines.add(PdfLine('${ar ? 'فصيلة الدم' : 'Blood type'}: ${blood ?? '-'}   |   ${ar ? 'الحساسية' : 'Allergies'}: ${allergies ?? '-'}   |   ${ar ? 'الحالات' : 'Conditions'}: ${cond ?? '-'}', size: 22, gapBefore: 14));
    lines.add(PdfLine(ar ? 'آخر القياسات' : 'Latest readings', size: 28, bold: true, gapBefore: 18));
    for (final t in recordTypes) {
      final r = await db.all('records', where: 'type=?', args: [t.id], order: 'at DESC', limit: 1);
      if (r.isEmpty) continue;
      final x = r.first;
      final v = t.dual ? '${fmtNum(x['v1'] as num)}/${fmtNum(x['v2'] as num)}' : fmtNum(x['v1'] as num);
      lines.add(PdfLine('${ar ? t.ar : t.en}: $v ${t.unit}   (${dateStr(DateTime.fromMillisecondsSinceEpoch(x['at'] as int))})', size: 24, gapBefore: 8));
    }
    lines.add(PdfLine(ar ? 'الأدوية الحالية' : 'Current medicines', size: 28, bold: true, gapBefore: 18));
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final m in await db.all('meds')) {
      final end = m['end'] as int?;
      if (end != null && end < now) continue;
      lines.add(PdfLine('${m['name']}  -  ${m['instructions'] ?? ''}  ${m['times'] ?? ''}', size: 24, gapBefore: 8));
    }
    lines.add(PdfLine(ar ? 'المواعيد القادمة' : 'Upcoming appointments', size: 28, bold: true, gapBefore: 18));
    for (final a in await db.all('appts', where: 'at>=?', args: [now], order: 'at ASC', limit: 5)) {
      lines.add(PdfLine('${dtStr(DateTime.fromMillisecondsSinceEpoch(a['at'] as int))}  ${a['doctor'] ?? ''}  ${a['specialty'] ?? ''}', size: 24, gapBefore: 8));
    }
    final f = await buildPdf(lines: lines, rtl: ar, fileName: 'medsense_summary.pdf');
    await SharePlus.instance.share(ShareParams(files: [XFile(f.path)], text: 'MedSense AI'));
  }
}

class BmiScreen extends StatefulWidget {
  const BmiScreen({super.key});
  @override
  State<BmiScreen> createState() => _BmiState();
}

class _BmiState extends State<BmiScreen> {
  final w = TextEditingController(), h = TextEditingController();
  String? res;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.tr('BMI calculator', 'حاسبة كتلة الجسم'))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(controller: w, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: context.tr('Weight (kg)', 'الوزن (كجم)'))),
          const SizedBox(height: 10),
          TextField(controller: h, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: context.tr('Height (cm)', 'الطول (سم)'))),
          const SizedBox(height: 12),
          FilledButton(onPressed: () {
            final kg = double.tryParse(w.text), cm = double.tryParse(h.text);
            if (kg == null || cm == null || kg < 20 || kg > 400 || cm < 80 || cm > 250) { setState(() => res = context.tr('Enter a weight of 20-400 kg and a height of 80-250 cm.', 'دخّل وزن من 20 لـ 400 كجم وطول من 80 لـ 250 سم.')); return; }
            final b = bmi(kg, cm);
            setState(() => res = '${b.toStringAsFixed(1)}  -  ${bmiBand(b, context.isAr)}');
          }, child: Text(context.tr('Calculate', 'احسب'))),
          if (res != null) Padding(padding: const EdgeInsets.only(top: 16), child: Text(res!, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
          const SizedBox(height: 16),
          FlagChip('watch', context.tr('BMI is a rough screening number for adults. It ignores muscle, age and body shape. It is not a diagnosis.', 'كتلة الجسم رقم تقريبي للبالغين. مابيحسبش العضلات ولا السن ولا شكل الجسم. مش تشخيص.')),
        ]),
      );
}

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final ar = context.isAr;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Test guide', 'دليل التحاليل'))),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        for (final t in glossary)
          Card(child: ExpansionTile(
            title: Text(ar ? t.ar : t.en, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('${t.typical} ${t.unit}'),
            childrenPadding: const EdgeInsets.all(14),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ar ? t.whatAr : t.whatEn),
              if ((ar ? t.highAr : t.highEn).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${context.tr('If high', 'لو عالي')}: ${ar ? t.highAr : t.highEn}')),
              if ((ar ? t.lowAr : t.lowEn).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${context.tr('If low', 'لو واطي')}: ${ar ? t.lowAr : t.lowEn}')),
              const SizedBox(height: 8),
              Text(context.tr('General adult range; your lab\'s printed range and your doctor decide what is right for you.', 'مدى عام للبالغين. مدى معملك المطبوع وطبيبك هم اللي يحددوا المناسب لك.'), style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
            ],
          )),
      ]),
    );
  }
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Settings', 'الإعدادات'))),
      body: ListView(children: [
        ListTile(title: Text(context.tr('Language', 'اللغة')), trailing: SegmentedButton<String>(segments: const [ButtonSegment(value: 'ar', label: Text('عربي')), ButtonSegment(value: 'en', label: Text('EN'))], selected: {s.lang}, onSelectionChanged: (v) => n.setLang(v.first))),
        ListTile(title: Text(context.tr('Theme', 'المظهر')), trailing: SegmentedButton<ThemeMode>(segments: [ButtonSegment(value: ThemeMode.system, icon: const Icon(Icons.brightness_auto)), ButtonSegment(value: ThemeMode.light, icon: const Icon(Icons.light_mode)), ButtonSegment(value: ThemeMode.dark, icon: const Icon(Icons.dark_mode))], selected: {s.theme}, onSelectionChanged: (v) => n.setTheme(v.first))),
        SwitchListTile(title: Text(context.tr('Larger text', 'خط أكبر')), value: s.bigText, onChanged: n.setBigText),
        SwitchListTile(title: Text(context.tr('App lock (phone PIN / fingerprint)', 'قفل التطبيق (PIN / بصمة)')), subtitle: Text(context.tr('Uses your phone\'s own screen lock.', 'بيستخدم قفل شاشة الموبايل.')), value: s.appLock, onChanged: n.setAppLock),
      ]),
    );
  }
}

class PrivacyScreen extends ConsumerWidget {
  const PrivacyScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(dbProvider)!;
    final user = ref.watch(authProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Privacy and data', 'الخصوصية والبيانات'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(context.tr('Your health data stays on this phone. Only your email and password go to Firebase Authentication for sign-in. Reports are read on the device and are never uploaded. There is no analytics and no ads.', 'بياناتك الصحية بتفضل على الموبايل ده. بس الإيميل وكلمة السر بيروحوا Firebase Authentication لتسجيل الدخول. التقارير بتتقرا على الجهاز ومابتترفعش. مفيش تحليلات ولا إعلانات.')),
        const SizedBox(height: 8),
        Text(context.tr('Data is stored in the app\'s private storage, protected by Android, but the database file is not additionally encrypted.', 'البيانات في مخزن التطبيق الخاص ومحمية بأندرويد، لكن ملف قاعدة البيانات مش مشفر بشكل إضافي.'), style: TextStyle(color: Theme.of(context).hintColor)),
        const SizedBox(height: 12),
        FutureBuilder<Map<String, int>>(future: db.counts(), builder: (c, s) => s.hasData ? Wrap(spacing: 8, children: [for (final e in s.data!.entries) Chip(label: Text('${e.key}: ${e.value}'))]) : const SizedBox()),
        const SizedBox(height: 12),
        OutlinedButton.icon(icon: const Icon(Icons.download), label: Text(context.tr('Export my data (JSON)', 'تصدير بياناتي (JSON)')), onPressed: () async {
          final j = await db.exportJson();
          final dir = Directory.systemTemp;
          final f = File('${dir.path}/medsense_export.json')..writeAsStringSync(j);
          await SharePlus.instance.share(ShareParams(files: [XFile(f.path)]));
        }),
        OutlinedButton.icon(icon: const Icon(Icons.delete_sweep_outlined), label: Text(context.tr('Delete all data on this phone', 'مسح كل البيانات على الموبايل')), onPressed: () async {
          if (await confirmDialog(context, context.tr('Delete all local data?', 'مسح كل البيانات؟'), context.tr('This cannot be undone.', 'مش هينفع تتراجع.'))) {
            await db.wipe();
            ref.read(tickProvider.notifier).bump();
            if (context.mounted) snack(context, context.tr('Deleted', 'اتمسحت'));
          }
        }),
        const Divider(height: 32),
        if (user != null) ...[
          Text(user.email),
          OutlinedButton.icon(icon: const Icon(Icons.logout), label: Text(context.tr('Sign out', 'تسجيل الخروج')), onPressed: () async { await ref.read(authServiceProvider).signOut(); if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst); }),
          TextButton.icon(style: TextButton.styleFrom(foregroundColor: Brand.bad), icon: const Icon(Icons.person_remove_outlined), label: Text(context.tr('Delete my account', 'مسح حسابي')), onPressed: () => _deleteAcc(context, ref)),
        ] else
          Text(context.tr('You are using guest mode (no account).', 'إنت في وضع الضيف (بدون حساب).')),
      ]),
    );
  }

  Future<void> _deleteAcc(BuildContext c, WidgetRef ref) async {
    final p = TextEditingController();
    final ok = await showDialog<bool>(context: c, builder: (x) => AlertDialog(
      title: Text(x.tr('Delete account', 'مسح الحساب')),
      content: TextField(controller: p, obscureText: true, decoration: InputDecoration(labelText: x.tr('Confirm with your password', 'أكد بكلمة السر'))),
      actions: [TextButton(onPressed: () => Navigator.pop(x, false), child: Text(x.tr('Cancel', 'إلغاء'))), FilledButton(onPressed: () => Navigator.pop(x, true), child: Text(x.tr('Delete', 'مسح')))],
    ));
    if (ok != true) return;
    try {
      final db = ref.read(dbProvider);
      await ref.read(authServiceProvider).deleteAccount(p.text);
      await db?.closeAndDelete();
      if (c.mounted) Navigator.of(c).popUntil((r) => r.isFirst);
    } catch (e) {
      if (c.mounted) snack(c, c.tr('Could not delete the account. Check the password.', 'ماقدرتش أمسح الحساب. راجع كلمة السر.'));
    }
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.tr('About and limits', 'عن التطبيق وحدوده'))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Text('MedSense AI 0.1', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('${context.tr('Developer', 'المطوّر')}: احمد عصام محمد توفيق حسن'),
          const SizedBox(height: 8),
          const Disclaimer(),
          const SizedBox(height: 12),
          Text(context.tr('Limits: no server or admin dashboard; data lives on this phone; the assistant is rule-based, not a language model; the report reader handles Latin-script text best and can make mistakes, so you confirm every value; reminders are local notifications.', 'الحدود: مفيش سيرفر ولا لوحة إدارة، البيانات على الموبايل، المساعد قائم على قواعد مش نموذج لغوي، قارئ التقارير أفضل مع النص اللاتيني وممكن يغلط فإنت بتأكد كل قيمة، والتذكيرات إشعارات محلية.')),
        ]),
      );
}
