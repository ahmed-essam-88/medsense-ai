import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/auth.dart';
import '../core/i18n.dart';
import '../core/settings.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../data/db.dart';
import '../data/rules.dart';
import 'assistant.dart';
import 'auth_screens.dart';
import 'meds.dart';
import 'more.dart';
import 'records.dart';
import 'reports.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});
  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _i = 0;
  void go(int i) => setState(() => _i = i);

  @override
  Widget build(BuildContext context) {
    final guest = ref.watch(settingsProvider).guest && ref.watch(authProvider) == null;
    final db = ref.watch(dbProvider);
    Widget gate(Widget w) {
      if (guest) return const GuestLock();
      if (db == null) return const LoadingBox();
      return w;
    }
    final pages = [
      gate(Dashboard(goTab: go)),
      gate(const RecordsScreen()),
      gate(const ReportsScreen()),
      const AssistantScreen(),
      const MoreScreen(),
    ];
    return Scaffold(
      body: SafeArea(child: AnimatedSwitcher(duration: const Duration(milliseconds: 200), child: KeyedSubtree(key: ValueKey(_i), child: pages[_i]))),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: go,
        destinations: [
          NavigationDestination(icon: const Icon(Icons.dashboard_outlined), selectedIcon: const Icon(Icons.dashboard), label: context.tr('Home', 'الرئيسية')),
          NavigationDestination(icon: const Icon(Icons.monitor_heart_outlined), selectedIcon: const Icon(Icons.monitor_heart), label: context.tr('Records', 'السجلات')),
          NavigationDestination(icon: const Icon(Icons.description_outlined), selectedIcon: const Icon(Icons.description), label: context.tr('Reports', 'التقارير')),
          NavigationDestination(icon: const Icon(Icons.smart_toy_outlined), selectedIcon: const Icon(Icons.smart_toy), label: context.tr('Assistant', 'المساعد')),
          NavigationDestination(icon: const Icon(Icons.menu), label: context.tr('More', 'المزيد')),
        ],
      ),
    );
  }
}

class GuestLock extends ConsumerWidget {
  const GuestLock({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => EmptyState(
        Icons.lock_outline,
        context.tr('Account needed', 'محتاج حساب'),
        context.tr('Guest mode is for learning only. Create a free account to save records, reports and reminders.', 'وضع الضيف للتعلم فقط. اعمل حساب مجاني عشان تحفظ السجلات والتقارير والتذكيرات.'),
        action: FilledButton(onPressed: () => ref.read(settingsProvider.notifier).setGuest(false), child: Text(context.tr('Sign in or create account', 'تسجيل الدخول أو إنشاء حساب'))),
      );
}

class Dashboard extends ConsumerStatefulWidget {
  final void Function(int) goTab;
  const Dashboard({super.key, required this.goTab});
  @override
  ConsumerState<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends ConsumerState<Dashboard> {
  Future<Map<String, dynamic>> _load(Db db) async {
    final latest = <Map<String, Object?>>[];
    for (final t in recordTypes.where((t) => t.id != 'custom')) {
      final r = await db.all('records', where: 'type=?', args: [t.id], order: 'at DESC', limit: 1);
      if (r.isNotEmpty) latest.add(r.first);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final appts = await db.all('appts', where: 'at>=? AND done=0', args: [now], order: 'at ASC', limit: 3);
    final reports = await db.all('reports', order: 'created DESC', limit: 3);
    final recent = await db.all('records', order: 'at DESC', limit: 5);
    final name = await db.getKv('name');
    final meds = await todayDoses(db);
    return {'latest': latest, 'appts': appts, 'reports': reports, 'recent': recent, 'name': name, 'meds': meds};
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(dbProvider)!;
    ref.watch(tickProvider);
    final u = ref.watch(authProvider);
    return FutureBuilder<Map<String, dynamic>>(
      future: _load(db),
      builder: (c, snap) {
        if (snap.hasError) return ErrorBox(snap.error!);
        if (!snap.hasData) return const LoadingBox();
        final d = snap.data!;
        final latest = d['latest'] as List<Map<String, Object?>>;
        final appts = d['appts'] as List<Map<String, Object?>>;
        final reports = d['reports'] as List<Map<String, Object?>>;
        final recent = d['recent'] as List<Map<String, Object?>>;
        final doses = d['meds'] as List<Dose>;
        final name = (d['name'] as String?)?.trim();
        final shown = (name != null && name.isNotEmpty) ? name : (u?.email.split('@').first ?? '');
        final pending = doses.where((x) => x.status == 'pending').length;
        final alerts = <Widget>[];
        for (final r in latest) {
          final f = flagFor(r['type'] as String, (r['v1'] as num).toDouble(), (r['v2'] as num?)?.toDouble(), (r['unit'] ?? '') as String);
          if (f != null && f.level != 'ok') {
            alerts.add(Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FlagChip(f.level, '${c.isAr ? typeOf(r['type'] as String).ar : typeOf(r['type'] as String).en}: ${c.isAr ? f.ar : f.en}'),
            ));
          }
        }
        return RefreshIndicator(
          onRefresh: () async => ref.read(tickProvider.notifier).bump(),
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Brand.navy, Brand.blue], begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(c.tr('Hello${shown.isEmpty ? '' : ', $shown'}', 'أهلا${shown.isEmpty ? '' : ' $shown'}'),
                    style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                  pending > 0 ? c.tr('$pending medicine dose(s) still pending today', 'باقي $pending جرعة دوا النهارده') : c.tr('Nothing pending today', 'مفيش حاجة معلقة النهارده'),
                  style: const TextStyle(color: Brand.cyan),
                ),
                const SizedBox(height: 14),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  _qa(c, Icons.add_chart, c.tr('Add reading', 'قراءة جديدة'), () async { await Navigator.push(c, MaterialPageRoute(builder: (_) => const RecordForm())); }),
                  _qa(c, Icons.document_scanner_outlined, c.tr('Scan report', 'حلل تقرير'), () => widget.goTab(2)),
                  _qa(c, Icons.medication_outlined, c.tr('Medicines', 'الأدوية'), () => Navigator.push(c, MaterialPageRoute(builder: (_) => const MedsScreen()))),
                  _qa(c, Icons.smart_toy_outlined, c.tr('Ask assistant', 'اسأل المساعد'), () => widget.goTab(3)),
                ]),
              ]),
            ),
            const SizedBox(height: 12),
            const VerifyBanner(),
            if (alerts.isNotEmpty) Section(c.tr('Worth a look', 'يستحق الانتباه'), Column(children: alerts)),
            Section(c.tr('Latest measurements', 'آخر القياسات'),
                latest.isEmpty
                    ? Card(child: Pad(Text(c.tr('No readings yet. Add your first one with "Add reading".', 'مفيش قراءات لسه. أضف أول قراءة من "قراءة جديدة".'))))
                    : Wrap(spacing: 10, runSpacing: 10, children: [for (final r in latest) _tile(c, r)])),
            Section(c.tr("Today's medicines", 'أدوية النهارده'), Card(
              child: doses.isEmpty
                  ? Pad(Text(c.tr('No scheduled medicines today.', 'مفيش أدوية مجدولة النهارده.')))
                  : Column(children: [for (final x in doses.take(4)) ListTile(dense: true, leading: Icon(x.status == 'taken' ? Icons.check_circle : x.status == 'missed' ? Icons.cancel : Icons.schedule, color: x.status == 'taken' ? Brand.ok : x.status == 'missed' ? Brand.bad : Brand.warn), title: Text(x.name), trailing: Text(x.time))]),
            ), trailing: TextButton(onPressed: () => Navigator.push(c, MaterialPageRoute(builder: (_) => const MedsScreen())), child: Text(c.tr('Open', 'فتح')))),
            Section(c.tr('Upcoming appointments', 'المواعيد القادمة'), Card(
              child: appts.isEmpty
                  ? Pad(Text(c.tr('No upcoming appointments.', 'مفيش مواعيد قادمة.')))
                  : Column(children: [for (final a in appts) ListTile(leading: const Icon(Icons.event, color: Brand.blue), title: Text('${a['doctor'] ?? ''}'), subtitle: Text('${a['specialty'] ?? ''}'), trailing: Text(dtStr(DateTime.fromMillisecondsSinceEpoch(a['at'] as int)), style: const TextStyle(fontSize: 12)))]),
            ), trailing: TextButton(onPressed: () => Navigator.push(c, MaterialPageRoute(builder: (_) => const AppointmentsScreen())), child: Text(c.tr('Open', 'فتح')))),
            Section(c.tr('Recent reports', 'آخر التقارير'), Card(
              child: reports.isEmpty
                  ? Pad(Text(c.tr('No reports analyzed yet.', 'لسه ما حللتش تقارير.')))
                  : Column(children: [for (final r in reports) ListTile(leading: const Icon(Icons.description_outlined), title: Text('${r['title']}'), subtitle: Text(dateStr(DateTime.fromMillisecondsSinceEpoch(r['date'] as int))))]),
            )),
            Section(c.tr('Activity timeline', 'سجل النشاط'), Card(
              child: recent.isEmpty
                  ? Pad(Text(c.tr('Your activity will appear here.', 'نشاطك هيظهر هنا.')))
                  : Column(children: [for (final r in recent) ListTile(dense: true, leading: const Icon(Icons.timeline, size: 20), title: Text(c.isAr ? typeOf(r['type'] as String).ar : typeOf(r['type'] as String).en), subtitle: Text(dtStr(DateTime.fromMillisecondsSinceEpoch(r['at'] as int))), trailing: Text(_val(r)))]),
            )),
            const SizedBox(height: 8),
            const Disclaimer(),
          ]),
        );
      },
    );
  }

  Widget _qa(BuildContext c, IconData i, String t, VoidCallback f) => ActionChip(
        avatar: Icon(i, size: 18, color: Brand.navy), label: Text(t), onPressed: f, backgroundColor: Colors.white,
        labelStyle: const TextStyle(color: Brand.navy, fontWeight: FontWeight.w700),
      );

  String _val(Map<String, Object?> r) {
    final v1 = (r['v1'] as num).toDouble(), v2 = (r['v2'] as num?)?.toDouble();
    return '${v2 != null ? '${fmtNum(v1)}/${fmtNum(v2)}' : fmtNum(v1)} ${r['unit'] ?? ''}';
  }

  Widget _tile(BuildContext c, Map<String, Object?> r) {
    final t = typeOf(r['type'] as String);
    final f = flagFor(t.id, (r['v1'] as num).toDouble(), (r['v2'] as num?)?.toDouble(), (r['unit'] ?? '') as String);
    final col = f == null ? Theme.of(c).colorScheme.primary : f.level == 'urgent' ? Brand.bad : f.level == 'watch' ? Brand.warn : Brand.ok;
    return SizedBox(
      width: (MediaQuery.of(c).size.width - 42) / 2,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(c.isAr ? t.ar : t.en, style: TextStyle(fontSize: 12.5, color: Theme.of(c).hintColor), maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 6),
            Text(_val(r), style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: col)),
            Text(dateStr(DateTime.fromMillisecondsSinceEpoch(r['at'] as int)), style: const TextStyle(fontSize: 11.5)),
          ]),
        ),
      ),
    );
  }
}
