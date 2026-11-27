import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../data/db.dart';
import '../data/rules.dart';

String recVal(Map<String, Object?> r) {
  final v1 = (r['v1'] as num).toDouble(), v2 = (r['v2'] as num?)?.toDouble();
  return '${v2 != null ? '${fmtNum(v1)}/${fmtNum(v2)}' : fmtNum(v1)} ${r['unit'] ?? ''}'.trim();
}

class RecordsScreen extends ConsumerStatefulWidget {
  const RecordsScreen({super.key});
  @override
  ConsumerState<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends ConsumerState<RecordsScreen> {
  String? _type;

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(dbProvider)!;
    ref.watch(tickProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Health records', 'السجلات الصحية')), actions: [
        IconButton(
          tooltip: context.tr('Trends', 'الاتجاهات'),
          icon: const Icon(Icons.show_chart),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AnalyticsScreen(initial: _type ?? 'bp'))),
        ),
        IconButton(
          tooltip: context.tr('Allergies and history', 'الحساسية والتاريخ المرضي'),
          icon: const Icon(Icons.medical_information_outlined),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen())),
        ),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RecordForm(type: _type))),
        icon: const Icon(Icons.add), label: Text(context.tr('Add', 'إضافة')),
      ),
      body: Column(children: [
        SizedBox(
          height: 52,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
            Padding(padding: const EdgeInsets.all(4), child: ChoiceChip(label: Text(context.tr('All', 'الكل')), selected: _type == null, onSelected: (_) => setState(() => _type = null))),
            for (final t in recordTypes)
              Padding(padding: const EdgeInsets.all(4), child: ChoiceChip(label: Text(context.isAr ? t.ar : t.en), selected: _type == t.id, onSelected: (_) => setState(() => _type = t.id))),
          ]),
        ),
        Expanded(
          child: FutureBuilder<List<Map<String, Object?>>>(
            future: db.all('records', where: _type == null ? null : 'type=?', args: _type == null ? null : [_type], order: 'at DESC', limit: 300),
            builder: (c, s) {
              if (s.hasError) return ErrorBox(s.error!);
              if (!s.hasData) return const LoadingBox();
              final rows = s.data!;
              if (rows.isEmpty) {
                return EmptyState(Icons.monitor_heart_outlined, c.tr('No records yet', 'مفيش سجلات لسه'),
                    c.tr('Add blood pressure, heart rate, glucose, temperature, sleep and more. Only values you enter or confirm are shown.', 'أضف ضغط وسكر ونبض وحرارة ونوم وغيره. بنعرض بس القيم اللي بتدخلها أو تأكدها.'));
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                itemCount: rows.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (c, i) {
                  final r = rows[i];
                  final t = typeOf(r['type'] as String);
                  final f = flagFor(t.id, (r['v1'] as num).toDouble(), (r['v2'] as num?)?.toDouble(), (r['unit'] ?? '') as String);
                  final col = f == null ? Theme.of(c).colorScheme.primary : f.level == 'urgent' ? Brand.bad : f.level == 'watch' ? Brand.warn : Brand.ok;
                  return Dismissible(
                    key: ValueKey('rec${r['id']}'),
                    background: Container(color: Brand.bad, alignment: AlignmentDirectional.centerStart, padding: const EdgeInsets.all(20), child: const Icon(Icons.delete, color: Colors.white)),
                    confirmDismiss: (_) => confirmDialog(c, c.tr('Delete record?', 'حذف السجل؟'), c.tr('This cannot be undone.', 'مش هينفع التراجع.')),
                    onDismissed: (_) async { await db.delete('records', r['id'] as int); ref.read(tickProvider.notifier).bump(); },
                    child: Card(
                      child: ListTile(
                        onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => RecordForm(existing: r))),
                        leading: CircleAvatar(backgroundColor: col.withValues(alpha: 0.15), child: Icon(Icons.favorite_border, color: col)),
                        title: Text('${c.isAr ? t.ar : t.en}: ${recVal(r)}', style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${dtStr(DateTime.fromMillisecondsSinceEpoch(r['at'] as int))}  •  ${r['source'] ?? ''}${(r['confirmed'] ?? 1) == 0 ? '  •  ${c.tr('unconfirmed', 'غير مؤكد')}' : ''}${((r['note'] ?? '') as String).isEmpty ? '' : '\n${r['note']}'}'),
                        isThreeLine: ((r['note'] ?? '') as String).isNotEmpty,
                        trailing: f == null || f.level == 'ok' ? null : Icon(f.level == 'urgent' ? Icons.warning_amber_rounded : Icons.visibility_outlined, color: col),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }
}

class RecordForm extends ConsumerStatefulWidget {
  final String? type;
  final Map<String, Object?>? existing;
  const RecordForm({super.key, this.type, this.existing});
  @override
  ConsumerState<RecordForm> createState() => _RecordFormState();
}

class _RecordFormState extends ConsumerState<RecordForm> {
  late String _type = widget.existing?['type'] as String? ?? widget.type ?? 'bp';
  final _v1 = TextEditingController(), _v2 = TextEditingController(), _note = TextEditingController(), _unit = TextEditingController();
  DateTime _at = DateTime.now();
  String _source = 'manual';
  bool _confirmed = true;
  String? _err;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _v1.text = fmtNum((e['v1'] as num));
      if (e['v2'] != null) _v2.text = fmtNum((e['v2'] as num));
      _note.text = (e['note'] ?? '') as String;
      _unit.text = (e['unit'] ?? '') as String;
      _at = DateTime.fromMillisecondsSinceEpoch(e['at'] as int);
      _source = (e['source'] ?? 'manual') as String;
      _confirmed = (e['confirmed'] ?? 1) == 1;
    } else {
      _unit.text = typeOf(_type).unit;
    }
  }

  Future<void> _save() async {
    final t = typeOf(_type);
    final v1 = double.tryParse(_v1.text.trim().replaceAll(',', '.'));
    final v2 = t.dual ? double.tryParse(_v2.text.trim().replaceAll(',', '.')) : null;
    if (v1 == null || (t.dual && v2 == null)) { setState(() => _err = context.tr('Enter a number.', 'اكتب رقم.')); return; }
    var lo = t.min, hi = t.max;
    if (_unit.text == '°F') { lo = 86; hi = 113; }
    if (_unit.text == 'mmol/L') { lo = 0.5; hi = 50; }
    for (final v in [v1, ?v2]) {
      if (v < lo || v > hi) {
        setState(() => _err = context.tr('This value looks impossible (${fmtNum(lo)} to ${fmtNum(hi)}). Check the number and unit.', 'القيمة دي مش منطقية (من ${fmtNum(lo)} إلى ${fmtNum(hi)}). راجع الرقم والوحدة.'));
        return;
      }
    }
    if (t.dual && v1 <= v2!) { setState(() => _err = context.tr('Systolic (top) must be higher than diastolic (bottom).', 'الرقم الأعلى لازم يكون أكبر من الأدنى.')); return; }
    final db = ref.read(dbProvider)!;
    final m = {'type': _type, 'v1': v1, 'v2': v2, 'unit': _unit.text.trim(), 'at': _at.millisecondsSinceEpoch, 'note': _note.text.trim(), 'source': _source, 'confirmed': _confirmed ? 1 : 0};
    if (widget.existing != null) {
      await db.update('records', m, widget.existing!['id'] as int);
    } else {
      await db.insert('records', m);
    }
    ref.read(tickProvider.notifier).bump();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = typeOf(_type);
    final preview = double.tryParse(_v1.text.replaceAll(',', '.'));
    final f = preview == null ? null : flagFor(_type, preview, double.tryParse(_v2.text.replaceAll(',', '.')), _unit.text);
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? context.tr('New record', 'سجل جديد') : context.tr('Edit record', 'تعديل السجل'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        DropdownButtonFormField<String>(
          initialValue: _type,
          decoration: InputDecoration(labelText: context.tr('Type', 'النوع')),
          items: [for (final x in recordTypes) DropdownMenuItem(value: x.id, child: Text(context.isAr ? x.ar : x.en))],
          onChanged: widget.existing != null ? null : (v) => setState(() { _type = v!; _unit.text = typeOf(v).unit; _v2.clear(); }),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: TextField(controller: _v1, keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: t.dual ? context.tr('Systolic (top)', 'الانقباضي (الأعلى)') : context.tr('Value', 'القيمة')))),
          if (t.dual) ...[const SizedBox(width: 10), Expanded(child: TextField(controller: _v2, keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: context.tr('Diastolic (bottom)', 'الانبساطي (الأدنى)'))))],
        ]),
        const SizedBox(height: 12),
        if (t.units.isNotEmpty)
          DropdownButtonFormField<String>(
            initialValue: t.units.contains(_unit.text) ? _unit.text : t.units.first,
            decoration: InputDecoration(labelText: context.tr('Unit (never converted automatically)', 'الوحدة (مابتتحولش تلقائيا)')),
            items: [for (final u in t.units) DropdownMenuItem(value: u, child: Text(u))],
            onChanged: (v) => setState(() => _unit.text = v!),
          )
        else
          TextField(controller: _unit, decoration: InputDecoration(labelText: context.tr('Unit', 'الوحدة'))),
        const SizedBox(height: 12),
        ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: Theme.of(context).dividerColor)),
          leading: const Icon(Icons.event), title: Text(dtStr(_at)), trailing: const Icon(Icons.edit_calendar),
          onTap: () async { final d = await pickDateTime(context, _at); if (d != null) setState(() => _at = d); },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _source,
          decoration: InputDecoration(labelText: context.tr('Data source', 'مصدر البيانات')),
          items: [
            DropdownMenuItem(value: 'manual', child: Text(context.tr('Typed by me', 'كتبتها بنفسي'))),
            DropdownMenuItem(value: 'home device', child: Text(context.tr('Home device (I read it)', 'جهاز منزلي (قرأتها)'))),
            DropdownMenuItem(value: 'clinic', child: Text(context.tr('Clinic / doctor', 'عيادة / طبيب'))),
            DropdownMenuItem(value: 'lab', child: Text(context.tr('Laboratory', 'معمل'))),
          ],
          onChanged: (v) => setState(() => _source = v!),
        ),
        const SizedBox(height: 12),
        TextField(controller: _note, maxLines: 2, decoration: InputDecoration(labelText: context.tr('Notes (optional)', 'ملاحظات (اختياري)'))),
        CheckboxListTile(value: _confirmed, onChanged: (v) => setState(() => _confirmed = v ?? true), controlAffinity: ListTileControlAffinity.leading, title: Text(context.tr('I confirm this value is correct', 'أؤكد إن القيمة صحيحة'))),
        if (f != null) FlagChip(f.level, context.isAr ? f.ar : f.en),
        if (_err != null) Padding(padding: const EdgeInsets.only(top: 8), child: FlagChip('urgent', _err!)),
        const SizedBox(height: 16),
        FilledButton(onPressed: _save, child: Text(context.tr('Save', 'حفظ'))),
        const SizedBox(height: 10),
        Text(context.tr('The note under the value is a general flag, not a diagnosis.', 'الملاحظة تحت القيمة تنبيه عام مش تشخيص.'), style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
      ]),
    );
  }
}

class AnalyticsScreen extends ConsumerStatefulWidget {
  final String initial;
  const AnalyticsScreen({super.key, this.initial = 'bp'});
  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  late String _type = widget.initial == 'custom' ? 'bp' : widget.initial;
  int _days = 30; // 0 = all
  DateTimeRange? _custom;

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(dbProvider)!;
    ref.watch(tickProvider);
    final t = typeOf(_type);
    final now = DateTime.now();
    final from = _custom?.start ?? (_days == 0 ? DateTime(2000) : now.subtract(Duration(days: _days)));
    final to = _custom?.end.add(const Duration(days: 1)) ?? now.add(const Duration(minutes: 1));
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Trends and summaries', 'الاتجاهات والملخصات'))),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: db.all('records', where: 'type=? AND at>=? AND at<=?', args: [_type, from.millisecondsSinceEpoch, to.millisecondsSinceEpoch], order: 'at ASC'),
        builder: (c, s) {
          if (s.hasError) return ErrorBox(s.error!);
          if (!s.hasData) return const LoadingBox();
          final rows = s.data!;
          // Do not mix units on one chart.
          final units = rows.map((r) => (r['unit'] ?? '') as String).toSet();
          final mixed = units.length > 1;
          return ListView(padding: const EdgeInsets.all(16), children: [
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: InputDecoration(labelText: c.tr('Measurement', 'القياس')),
              items: [for (final x in recordTypes.where((x) => x.id != 'custom')) DropdownMenuItem(value: x.id, child: Text(c.isAr ? x.ar : x.en))],
              onChanged: (v) => setState(() => _type = v!),
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: [
              for (final d in [7, 30, 90, 0])
                ChoiceChip(label: Text(d == 0 ? c.tr('All', 'الكل') : c.tr('$d days', '$d يوم')), selected: _custom == null && _days == d, onSelected: (_) => setState(() { _days = d; _custom = null; })),
              ActionChip(
                avatar: const Icon(Icons.date_range, size: 18),
                label: Text(_custom == null ? c.tr('Custom range', 'فترة محددة') : '${dateStr(_custom!.start)} → ${dateStr(_custom!.end)}'),
                onPressed: () async {
                  final r = await showDateRangePicker(context: c, firstDate: DateTime(2000), lastDate: DateTime.now());
                  if (r != null) setState(() => _custom = r);
                },
              ),
            ]),
            const SizedBox(height: 14),
            if (rows.isEmpty)
              SizedBox(height: 260, child: EmptyState(Icons.show_chart, c.tr('No data in this range', 'مفيش بيانات في الفترة دي'), c.tr('Add readings or pick another range.', 'أضف قراءات أو اختار فترة تانية.')))
            else if (mixed)
              FlagChip('watch', c.tr('These records use different units (${units.join(', ')}). They are not mixed on one chart. Edit records to use one unit.', 'السجلات دي بوحدات مختلفة (${units.join(', ')}). مش بنخلطها في رسم واحد. عدّل السجلات لوحدة واحدة.'))
            else ...[
              Card(child: Padding(padding: const EdgeInsets.fromLTRB(8, 16, 16, 8), child: SizedBox(height: 230, child: _chart(c, rows, t)))),
              const SizedBox(height: 12),
              _stats(c, db, rows, t, from, to),
            ],
            const SizedBox(height: 12),
            FlagChip('ok', c.tr('Charts show statistical trends in the values you entered. They are not medical conclusions.', 'الرسوم بتعرض اتجاهات إحصائية للقيم اللي دخلتها. مش استنتاجات طبية.')),
          ]);
        },
      ),
    );
  }

  Widget _chart(BuildContext c, List<Map<String, Object?>> rows, RType t) {
    List<FlSpot> spots(String k) => [for (final r in rows) if (r[k] != null) FlSpot((r['at'] as int).toDouble(), (r[k] as num).toDouble())];
    final minX = (rows.first['at'] as int).toDouble();
    final maxX = (rows.last['at'] as int).toDouble();
    final single = minX == maxX;
    final series = <LineChartBarData>[
      LineChartBarData(spots: spots('v1'), isCurved: true, barWidth: 3, color: Brand.blue, dotData: FlDotData(show: rows.length < 40), belowBarData: BarAreaData(show: !t.dual, color: Brand.blue.withValues(alpha: 0.1))),
      if (t.dual) LineChartBarData(spots: spots('v2'), isCurved: true, barWidth: 3, color: Brand.cyan, dotData: FlDotData(show: rows.length < 40)),
    ];
    return LineChart(LineChartData(
      minX: single ? minX - 43200000 : minX, maxX: single ? maxX + 43200000 : maxX,
      lineBarsData: series,
      gridData: const FlGridData(drawVerticalLine: false),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40)),
        bottomTitles: AxisTitles(sideTitles: SideTitles(
          showTitles: true, reservedSize: 28, interval: single ? 86400000 : ((maxX - minX) / 3).clamp(3600000, double.infinity),
          getTitlesWidget: (v, m) {
            final d = DateTime.fromMillisecondsSinceEpoch(v.toInt());
            return Padding(padding: const EdgeInsets.only(top: 6), child: Text('${d.day}/${d.month}', style: const TextStyle(fontSize: 10.5)));
          },
        )),
      ),
      lineTouchData: LineTouchData(touchTooltipData: LineTouchTooltipData(getTooltipItems: (spots) => [for (final s in spots) LineTooltipItem(fmtNum(s.y), const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))])),
    ));
  }

  Widget _stats(BuildContext c, Db db, List<Map<String, Object?>> rows, RType t, DateTime from, DateTime to) {
    final v1 = [for (final r in rows) (r['v1'] as num).toDouble()];
    double avg(List<double> l) => l.reduce((a, b) => a + b) / l.length;
    final days = rows.map((r) { final d = DateTime.fromMillisecondsSinceEpoch(r['at'] as int); return '${d.year}-${d.month}-${d.day}'; }).toSet().length;
    final spanDays = (to.difference(from.year < 2001 ? DateTime.fromMillisecondsSinceEpoch(rows.first['at'] as int) : from).inDays).clamp(1, 100000);
    final unit = (rows.first['unit'] ?? '') as String;
    var flagged = 0;
    for (final r in rows) {
      final f = flagFor(t.id, (r['v1'] as num).toDouble(), (r['v2'] as num?)?.toDouble(), (r['unit'] ?? '') as String);
      if (f != null && f.level != 'ok') flagged++;
    }
    final v2 = t.dual ? [for (final r in rows) (r['v2'] as num).toDouble()] : null;
    Widget cell(String a, String b) => Expanded(child: Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [Text(b, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)), const SizedBox(height: 2), Text(a, style: const TextStyle(fontSize: 11.5), textAlign: TextAlign.center)]))));
    return Column(children: [
      Row(children: [
        cell(c.tr('Average', 'المتوسط'), v2 != null ? '${fmtNum(avg(v1))}/${fmtNum(avg(v2))}' : fmtNum(avg(v1))),
        const SizedBox(width: 8),
        cell(c.tr('Lowest', 'الأقل'), fmtNum(v1.reduce((a, b) => a < b ? a : b))),
        const SizedBox(width: 8),
        cell(c.tr('Highest', 'الأعلى'), fmtNum(v1.reduce((a, b) => a > b ? a : b))),
      ]),
      const SizedBox(height: 8),
      Row(children: [
        cell(c.tr('Readings', 'القراءات'), '${rows.length}'),
        const SizedBox(width: 8),
        cell(c.tr('Days with data', 'أيام فيها بيانات'), '$days / $spanDays'),
        const SizedBox(width: 8),
        cell(c.tr('Flagged', 'منبهة'), '$flagged'),
      ]),
      const SizedBox(height: 8),
      FutureBuilder<List<Map<String, Object?>>>(
        future: db.all('records', where: 'type=? AND at>=? AND at<?', args: [t.id, from.subtract(to.difference(from)).millisecondsSinceEpoch, from.millisecondsSinceEpoch]),
        builder: (c2, s) {
          if (!s.hasData || s.data!.isEmpty || from.year < 2001) return const SizedBox.shrink();
          final prev = [for (final r in s.data!) (r['v1'] as num).toDouble()];
          final diff = avg(v1) - avg(prev);
          return FlagChip('ok', c.tr('Compared with the previous period of the same length: average ${diff >= 0 ? 'up' : 'down'} by ${fmtNum(diff.abs())} $unit (${prev.length} earlier readings).', 'مقارنة بالفترة السابقة بنفس الطول: المتوسط ${diff >= 0 ? 'زاد' : 'قل'} بمقدار ${fmtNum(diff.abs())} $unit (${prev.length} قراءة سابقة).'));
        },
      ),
    ]);
  }
}

/// Allergies and medical history entered voluntarily.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});
  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final _ctl = <String, TextEditingController>{for (final k in ['allergies', 'history', 'name', 'height', 'blood']) k: TextEditingController()};
  bool _loaded = false;

  Future<void> _load() async {
    final db = ref.read(dbProvider)!;
    for (final e in _ctl.entries) { e.value.text = await db.getKv(e.key) ?? ''; }
    if (mounted) setState(() => _loaded = true);
  }

  @override
  void initState() { super.initState(); _load(); }

  @override
  Widget build(BuildContext context) {
    final db = ref.read(dbProvider)!;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Profile and history', 'الملف والتاريخ'))),
      body: !_loaded ? const LoadingBox() : ListView(padding: const EdgeInsets.all(16), children: [
        Text(context.tr('Everything here is optional and stays on this phone.', 'كل ده اختياري وبيفضل على الموبايل.'), style: TextStyle(color: Theme.of(context).hintColor)),
        const SizedBox(height: 12),
        TextField(controller: _ctl['name'], decoration: InputDecoration(labelText: context.tr('Display name', 'الاسم'))),
        const SizedBox(height: 12),
        TextField(controller: _ctl['height'], keyboardType: TextInputType.number, decoration: InputDecoration(labelText: context.tr('Height (cm)', 'الطول (سم)'))),
        const SizedBox(height: 12),
        TextField(controller: _ctl['blood'], decoration: InputDecoration(labelText: context.tr('Blood type (if you know it)', 'فصيلة الدم (لو تعرفها)'))),
        const SizedBox(height: 12),
        TextField(controller: _ctl['allergies'], maxLines: 3, decoration: InputDecoration(labelText: context.tr('Allergies (you entered)', 'الحساسية (اللي دخلتها)'))),
        const SizedBox(height: 12),
        TextField(controller: _ctl['history'], maxLines: 5, decoration: InputDecoration(labelText: context.tr('Medical history (you entered)', 'التاريخ المرضي (اللي دخلته)'))),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () async {
            for (final e in _ctl.entries) { await db.setKv(e.key, e.value.text.trim()); }
            ref.read(tickProvider.notifier).bump();
            if (context.mounted) { snack(context, context.tr('Saved', 'تم الحفظ')); Navigator.pop(context); }
          },
          child: Text(context.tr('Save', 'حفظ')),
        ),
      ]),
    );
  }
}
