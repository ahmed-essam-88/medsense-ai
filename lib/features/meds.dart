import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/i18n.dart';
import '../core/providers.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../data/db.dart';
import '../data/notifier.dart';

class Dose {
  final int medId;
  final String name, time, day;
  final String status; // pending | taken | missed
  Dose(this.medId, this.name, this.time, this.day, this.status);
}

List<String> timesOf(Map<String, Object?> m) {
  try { return (jsonDecode((m['times'] ?? '[]') as String) as List).cast<String>(); } catch (_) { return []; }
}

Future<List<Dose>> todayDoses(Db db) async {
  final now = DateTime.now();
  final day = dateStr(now);
  final startMs = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
  final endMs = startMs + 86400000 - 1;
  final meds = await db.all('meds');
  final logs = await db.all('med_log', where: 'day=?', args: [day]);
  final out = <Dose>[];
  for (final m in meds) {
    final s = (m['start'] as int?) ?? 0, e = m['end'] as int?;
    if (s > endMs || (e != null && e < startMs)) continue;
    for (final t in timesOf(m)) {
      final l = logs.where((x) => x['med_id'] == m['id'] && x['time'] == t).toList();
      out.add(Dose(m['id'] as int, m['name'] as String, t, day, l.isEmpty ? 'pending' : l.last['status'] as String));
    }
  }
  out.sort((a, b) => a.time.compareTo(b.time));
  return out;
}

Future<void> scheduleMed(Notifier2 n, Map<String, Object?> m, int id, bool ar) async {
  for (var i = 0; i < 10; i++) { await n.cancel(1000 + id * 10 + i); }
  if ((m['remind'] ?? 1) != 1) return;
  final times = timesOf(m);
  for (var i = 0; i < times.length && i < 10; i++) {
    final p = times[i].split(':');
    await n.daily(1000 + id * 10 + i, ar ? 'موعد الدوا' : 'Medicine reminder', '${m['name']} ${ar ? 'الساعة' : 'at'} ${times[i]}', int.parse(p[0]), int.parse(p[1]));
  }
}

class MedsScreen extends ConsumerWidget {
  const MedsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(dbProvider)!;
    ref.watch(tickProvider);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr('Medicine organizer', 'منظم الأدوية')),
          bottom: TabBar(tabs: [Tab(text: context.tr('Today', 'النهارده')), Tab(text: context.tr('My medicines', 'أدويتي')), Tab(text: context.tr('History', 'السجل'))]),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MedForm())),
          icon: const Icon(Icons.add), label: Text(context.tr('Add medicine', 'إضافة دوا')),
        ),
        body: TabBarView(children: [
          FutureBuilder<List<Dose>>(
            future: todayDoses(db),
            builder: (c, s) {
              if (!s.hasData) return const LoadingBox();
              if (s.data!.isEmpty) return EmptyState(Icons.medication_outlined, c.tr('Nothing scheduled today', 'مفيش جرعات النهارده'), c.tr('Add a medicine with the times your doctor told you.', 'أضف دوا بالمواعيد اللي حددها طبيبك.'));
              return ListView(padding: const EdgeInsets.all(16), children: [
                for (final d in s.data!)
                  Card(
                    child: ListTile(
                      leading: Icon(d.status == 'taken' ? Icons.check_circle : d.status == 'missed' ? Icons.cancel : Icons.schedule, color: d.status == 'taken' ? Brand.ok : d.status == 'missed' ? Brand.bad : Brand.warn),
                      title: Text(d.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${d.time}  •  ${d.status == 'taken' ? c.tr('Taken', 'اتاخد') : d.status == 'missed' ? c.tr('Missed', 'فات') : c.tr('Pending', 'لسه')}'),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(icon: const Icon(Icons.check, color: Brand.ok), tooltip: c.tr('Taken', 'اتاخد'), onPressed: () => _log(ref, db, d, 'taken')),
                        IconButton(icon: const Icon(Icons.close, color: Brand.bad), tooltip: c.tr('Missed', 'فات'), onPressed: () => _log(ref, db, d, 'missed')),
                      ]),
                    ),
                  ),
                const SizedBox(height: 8),
                FlagChip('ok', c.tr('Reminders only repeat what you entered. The app never suggests doses or changes to your treatment.', 'التذكيرات بتكرر اللي دخلته بس. التطبيق ما بيقترحش جرعات ولا تغيير في علاجك.')),
              ]);
            },
          ),
          FutureBuilder<List<Map<String, Object?>>>(
            future: db.all('meds', order: 'name ASC'),
            builder: (c, s) {
              if (!s.hasData) return const LoadingBox();
              if (s.data!.isEmpty) return EmptyState(Icons.medication_liquid_outlined, c.tr('No medicines yet', 'مفيش أدوية لسه'), c.tr('Add what your doctor prescribed.', 'أضف اللي وصفه الدكتور.'));
              return ListView(padding: const EdgeInsets.all(16), children: [
                for (final m in s.data!)
                  Dismissible(
                    key: ValueKey('med${m['id']}'),
                    background: Container(color: Brand.bad, alignment: AlignmentDirectional.centerStart, padding: const EdgeInsets.all(20), child: const Icon(Icons.delete, color: Colors.white)),
                    confirmDismiss: (_) => confirmDialog(c, c.tr('Delete medicine?', 'حذف الدوا؟'), c.tr('Its reminders will be removed too.', 'التذكيرات هتتمسح كمان.')),
                    onDismissed: (_) async {
                      for (var i = 0; i < 10; i++) { await ref.read(notifierProvider).cancel(1000 + (m['id'] as int) * 10 + i); }
                      await db.delete('meds', m['id'] as int);
                      ref.read(tickProvider.notifier).bump();
                    },
                    child: Card(
                      child: ListTile(
                        onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => MedForm(existing: m))),
                        leading: const Icon(Icons.medication, color: Brand.blue),
                        title: Text('${m['name']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${m['instructions'] ?? ''}\n${timesOf(m).join('  ')}${(m['remind'] ?? 1) == 1 ? '' : '  (${c.tr('no reminder', 'بدون تذكير')})'}'),
                        isThreeLine: true,
                      ),
                    ),
                  ),
              ]);
            },
          ),
          _History(db),
        ]),
      ),
    );
  }

  Future<void> _log(WidgetRef ref, Db db, Dose d, String status) async {
    await db.d.delete('med_log', where: 'med_id=? AND day=? AND time=?', whereArgs: [d.medId, d.day, d.time]);
    await db.insert('med_log', {'med_id': d.medId, 'day': d.day, 'time': d.time, 'status': status, 'at': DateTime.now().millisecondsSinceEpoch});
    ref.read(tickProvider.notifier).bump();
  }
}

class _History extends StatelessWidget {
  final Db db;
  const _History(this.db);
  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, Object?>>>(
        future: db.d.rawQuery('SELECT l.*, m.name AS name FROM med_log l LEFT JOIN meds m ON m.id=l.med_id ORDER BY l.at DESC LIMIT 200'),
        builder: (c, s) {
          if (!s.hasData) return const LoadingBox();
          final rows = s.data!;
          if (rows.isEmpty) return EmptyState(Icons.history, c.tr('No history yet', 'مفيش سجل لسه'), c.tr('Mark doses as taken or missed to build your history.', 'علّم الجرعات اتاخدت أو فاتت عشان يتكون السجل.'));
          final taken = rows.where((r) => r['status'] == 'taken').length;
          return ListView(padding: const EdgeInsets.all(16), children: [
            Card(child: Pad(Text(c.tr('Logged doses: ${rows.length}. Taken: $taken (${(taken * 100 / rows.length).round()}%). This is only what you marked.', 'الجرعات المسجلة: ${rows.length}. اتاخدت: $taken (${(taken * 100 / rows.length).round()}%). ده بس اللي علّمته.')))),
            const SizedBox(height: 8),
            for (final r in rows)
              ListTile(dense: true, leading: Icon(r['status'] == 'taken' ? Icons.check_circle : Icons.cancel, color: r['status'] == 'taken' ? Brand.ok : Brand.bad), title: Text('${r['name'] ?? '?'}'), subtitle: Text('${r['day']} ${r['time']}')),
          ]);
        },
      );
}

class MedForm extends ConsumerStatefulWidget {
  final Map<String, Object?>? existing;
  const MedForm({super.key, this.existing});
  @override
  ConsumerState<MedForm> createState() => _MedFormState();
}

class _MedFormState extends ConsumerState<MedForm> {
  final _name = TextEditingController(), _ins = TextEditingController(), _notes = TextEditingController();
  List<String> _times = ['08:00'];
  DateTime _start = DateTime.now();
  DateTime? _end;
  bool _remind = true;
  String? _err;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _name.text = e['name'] as String;
      _ins.text = (e['instructions'] ?? '') as String;
      _notes.text = (e['notes'] ?? '') as String;
      _times = timesOf(e);
      _start = DateTime.fromMillisecondsSinceEpoch((e['start'] as int?) ?? DateTime.now().millisecondsSinceEpoch);
      _end = e['end'] == null ? null : DateTime.fromMillisecondsSinceEpoch(e['end'] as int);
      _remind = (e['remind'] ?? 1) == 1;
    }
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) { setState(() => _err = context.tr('Enter the medicine name.', 'اكتب اسم الدوا.')); return; }
    if (_times.isEmpty) { setState(() => _err = context.tr('Add at least one time.', 'أضف ميعاد واحد على الأقل.')); return; }
    final db = ref.read(dbProvider)!;
    final m = {'name': _name.text.trim(), 'instructions': _ins.text.trim(), 'times': jsonEncode(_times), 'start': DateTime(_start.year, _start.month, _start.day).millisecondsSinceEpoch, 'end': _end == null ? null : DateTime(_end!.year, _end!.month, _end!.day, 23, 59).millisecondsSinceEpoch, 'notes': _notes.text.trim(), 'remind': _remind ? 1 : 0};
    int id;
    if (widget.existing != null) { id = widget.existing!['id'] as int; await db.update('meds', m, id); } else { id = await db.insert('meds', m); }
    if (_remind) {
      final n = ref.read(notifierProvider);
      final ok = await n.requestPermission();
      if (!ok && mounted) snack(context, context.tr('Notifications are off. Enable them in phone settings to get reminders.', 'الإشعارات مقفولة. فعّلها من إعدادات الموبايل عشان توصلك التذكيرات.'));
      await scheduleMed(n, m, id, context.isAr);
    } else {
      await scheduleMed(ref.read(notifierProvider), m, id, context.isAr);
    }
    ref.read(tickProvider.notifier).bump();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.existing == null ? context.tr('Add medicine', 'إضافة دوا') : context.tr('Edit medicine', 'تعديل الدوا'))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(controller: _name, decoration: InputDecoration(labelText: context.tr('Medicine name', 'اسم الدوا'))),
          const SizedBox(height: 12),
          TextField(controller: _ins, maxLines: 2, decoration: InputDecoration(labelText: context.tr('Instructions exactly as prescribed', 'التعليمات زي ما اتوصفت'), helperText: context.tr('Copy from your prescription. The app does not suggest doses.', 'انسخها من الروشتة. التطبيق مابيقترحش جرعات.'))),
          const SizedBox(height: 12),
          Section(context.tr('Times each day', 'المواعيد كل يوم'), Wrap(spacing: 8, runSpacing: 8, children: [
            for (final t in _times) InputChip(label: Text(t), onDeleted: () => setState(() => _times.remove(t)), onPressed: () async {
              final p = t.split(':');
              final r = await showTimePicker(context: context, initialTime: TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1])));
              if (r != null) setState(() { _times[_times.indexOf(t)] = '${r.hour.toString().padLeft(2, '0')}:${r.minute.toString().padLeft(2, '0')}'; });
            }),
            ActionChip(avatar: const Icon(Icons.add, size: 18), label: Text(context.tr('Add time', 'إضافة ميعاد')), onPressed: () async {
              final r = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 20, minute: 0));
              if (r != null) setState(() => _times.add('${r.hour.toString().padLeft(2, '0')}:${r.minute.toString().padLeft(2, '0')}'));
            }),
          ])),
          ListTile(leading: const Icon(Icons.play_arrow), title: Text('${context.tr('Start', 'البداية')}: ${dateStr(_start)}'), onTap: () async {
            final d = await showDatePicker(context: context, initialDate: _start, firstDate: DateTime(2000), lastDate: DateTime(2100));
            if (d != null) setState(() => _start = d);
          }),
          ListTile(
            leading: const Icon(Icons.stop), title: Text('${context.tr('End', 'النهاية')}: ${_end == null ? context.tr('none (ongoing)', 'بدون (مستمر)') : dateStr(_end!)}'),
            trailing: _end == null ? null : IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() => _end = null)),
            onTap: () async {
              final d = await showDatePicker(context: context, initialDate: _end ?? _start, firstDate: _start, lastDate: DateTime(2100));
              if (d != null) setState(() => _end = d);
            },
          ),
          SwitchListTile(value: _remind, onChanged: (v) => setState(() => _remind = v), title: Text(context.tr('Remind me', 'ذكّرني'))),
          TextField(controller: _notes, maxLines: 2, decoration: InputDecoration(labelText: context.tr('Personal notes', 'ملاحظات شخصية'))),
          if (_err != null) Padding(padding: const EdgeInsets.only(top: 8), child: FlagChip('urgent', _err!)),
          const SizedBox(height: 16),
          FilledButton(onPressed: _save, child: Text(context.tr('Save', 'حفظ'))),
        ]),
      );
}

class AppointmentsScreen extends ConsumerWidget {
  const AppointmentsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(dbProvider)!;
    ref.watch(tickProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Appointments', 'المواعيد'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ApptForm())),
        icon: const Icon(Icons.add), label: Text(context.tr('Add', 'إضافة')),
      ),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: db.all('appts', order: 'at DESC'),
        builder: (c, s) {
          if (!s.hasData) return const LoadingBox();
          if (s.data!.isEmpty) return EmptyState(Icons.event_note_outlined, c.tr('No appointments', 'مفيش مواعيد'), c.tr('Add one and write down your questions in advance.', 'أضف موعد واكتب أسئلتك قبلها.'));
          final now = DateTime.now().millisecondsSinceEpoch;
          return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 90), children: [
            for (final a in s.data!)
              Dismissible(
                key: ValueKey('ap${a['id']}'),
                background: Container(color: Brand.bad, alignment: AlignmentDirectional.centerStart, padding: const EdgeInsets.all(20), child: const Icon(Icons.delete, color: Colors.white)),
                confirmDismiss: (_) => confirmDialog(c, c.tr('Delete appointment?', 'حذف الموعد؟'), c.tr('This cannot be undone.', 'مش هينفع التراجع.')),
                onDismissed: (_) async { await ref.read(notifierProvider).cancel(500000 + (a['id'] as int)); await db.delete('appts', a['id'] as int); ref.read(tickProvider.notifier).bump(); },
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => ApptForm(existing: a))),
                      leading: Icon(Icons.event, color: (a['at'] as int) >= now ? Brand.blue : Colors.grey),
                      title: Text('${a['doctor'] ?? ''}${((a['specialty'] ?? '') as String).isEmpty ? '' : ' • ${a['specialty']}'}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${dtStr(DateTime.fromMillisecondsSinceEpoch(a['at'] as int))}\n${a['location'] ?? ''}'),
                      isThreeLine: true,
                      trailing: (a['at'] as int) < now ? Text(c.tr('Past', 'سابق'), style: const TextStyle(fontSize: 12)) : null,
                    ),
                  ),
                ),
              ),
          ]);
        },
      ),
    );
  }
}

class ApptForm extends ConsumerStatefulWidget {
  final Map<String, Object?>? existing;
  const ApptForm({super.key, this.existing});
  @override
  ConsumerState<ApptForm> createState() => _ApptFormState();
}

class _ApptFormState extends ConsumerState<ApptForm> {
  final _doc = TextEditingController(), _spec = TextEditingController(), _loc = TextEditingController(), _notes = TextEditingController(), _q = TextEditingController();
  DateTime _at = DateTime.now().add(const Duration(days: 1));
  int _remind = 60;
  String? _err;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _doc.text = (e['doctor'] ?? '') as String; _spec.text = (e['specialty'] ?? '') as String; _loc.text = (e['location'] ?? '') as String;
      _notes.text = (e['notes'] ?? '') as String; _q.text = (e['questions'] ?? '') as String;
      _at = DateTime.fromMillisecondsSinceEpoch(e['at'] as int); _remind = (e['remind_min'] ?? 60) as int;
    }
  }

  Future<void> _save() async {
    if (_doc.text.trim().isEmpty) { setState(() => _err = context.tr('Enter the doctor or clinic name.', 'اكتب اسم الدكتور أو العيادة.')); return; }
    final db = ref.read(dbProvider)!;
    final m = {'doctor': _doc.text.trim(), 'specialty': _spec.text.trim(), 'at': _at.millisecondsSinceEpoch, 'location': _loc.text.trim(), 'notes': _notes.text.trim(), 'questions': _q.text.trim(), 'remind_min': _remind};
    int id;
    if (widget.existing != null) { id = widget.existing!['id'] as int; await db.update('appts', m, id); } else { id = await db.insert('appts', m); }
    final n = ref.read(notifierProvider);
    await n.cancel(500000 + id);
    if (_remind > 0) {
      await n.requestPermission();
      await n.once(500000 + id, context.isAr ? 'موعد طبي' : 'Appointment reminder', '${_doc.text.trim()} • ${timeStr(_at)}', _at.subtract(Duration(minutes: _remind)));
    }
    ref.read(tickProvider.notifier).bump();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.existing == null ? context.tr('New appointment', 'موعد جديد') : context.tr('Edit appointment', 'تعديل الموعد'))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(controller: _doc, decoration: InputDecoration(labelText: context.tr('Doctor / clinic', 'الدكتور / العيادة'))),
          const SizedBox(height: 12),
          TextField(controller: _spec, decoration: InputDecoration(labelText: context.tr('Specialty', 'التخصص'))),
          const SizedBox(height: 12),
          ListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: Theme.of(context).dividerColor)),
            leading: const Icon(Icons.event), title: Text(dtStr(_at)),
            onTap: () async { final d = await pickDateTime(context, _at, future: true); if (d != null) setState(() => _at = d); },
          ),
          const SizedBox(height: 12),
          TextField(controller: _loc, decoration: InputDecoration(labelText: context.tr('Location', 'المكان'))),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: _remind,
            decoration: InputDecoration(labelText: context.tr('Reminder', 'التذكير')),
            items: [
              DropdownMenuItem(value: 0, child: Text(context.tr('None', 'بدون'))),
              DropdownMenuItem(value: 30, child: Text(context.tr('30 minutes before', 'قبلها بنص ساعة'))),
              DropdownMenuItem(value: 60, child: Text(context.tr('1 hour before', 'قبلها بساعة'))),
              DropdownMenuItem(value: 1440, child: Text(context.tr('1 day before', 'قبلها بيوم'))),
            ],
            onChanged: (v) => setState(() => _remind = v!),
          ),
          const SizedBox(height: 12),
          TextField(controller: _q, maxLines: 4, decoration: InputDecoration(labelText: context.tr('Questions to ask (one per line)', 'أسئلة تسألها (سؤال في كل سطر)'))),
          const SizedBox(height: 12),
          TextField(controller: _notes, maxLines: 3, decoration: InputDecoration(labelText: context.tr('Notes', 'ملاحظات'))),
          if (_err != null) Padding(padding: const EdgeInsets.only(top: 8), child: FlagChip('urgent', _err!)),
          const SizedBox(height: 16),
          FilledButton(onPressed: _save, child: Text(context.tr('Save', 'حفظ'))),
        ]),
      );
}
