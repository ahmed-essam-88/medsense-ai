import 'dart:io';
import 'package:fl_chart/fl_chart.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../data/db.dart';
import '../data/ocr.dart';
import '../data/parser.dart';
import '../data/pdfgen.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  Future<void> _pick(BuildContext c, WidgetRef ref, String how) async {
    String? path;
    try {
      if (how == 'camera' || how == 'gallery') {
        final x = await ImagePicker().pickImage(source: how == 'camera' ? ImageSource.camera : ImageSource.gallery, imageQuality: 95);
        path = x?.path;
      } else {
        final r = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: okExt);
        path = r.isNotEmpty ? r.first.path : null;
      }
    } catch (e) {
      if (c.mounted) snack(c, c.tr('Could not open the file picker.', 'ماقدرتش أفتح اختيار الملفات.'));
      return;
    }
    if (path == null || !c.mounted) return;
    final ext = path.split('.').last.toLowerCase();
    if (!okExt.contains(ext)) { snack(c, c.tr('Unsupported file type. Use PDF, JPG or PNG.', 'نوع الملف غير مدعوم. استخدم PDF أو JPG أو PNG.')); return; }
    if (await File(path).length() > maxBytes) { snack(c, c.tr('File is larger than 15 MB.', 'الملف أكبر من 15 ميجا.')); return; }
    if (!c.mounted) return;
    await Navigator.push(c, MaterialPageRoute(builder: (_) => ReviewScreen(path: path!)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(dbProvider)!;
    ref.watch(tickProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Lab reports', 'تقارير التحاليل')), actions: [
        IconButton(tooltip: context.tr('Compare', 'مقارنة'), icon: const Icon(Icons.compare_arrows), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CompareScreen()))),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.document_scanner_outlined), label: Text(context.tr('Analyze report', 'حلل تقرير')),
        onPressed: () => showModalBottomSheet(context: context, builder: (x) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.photo_camera_outlined), title: Text(context.tr('Take a photo', 'صوّر بالكاميرا')), onTap: () { Navigator.pop(x); _pick(context, ref, 'camera'); }),
          ListTile(leading: const Icon(Icons.photo_library_outlined), title: Text(context.tr('Choose an image', 'اختار صورة')), onTap: () { Navigator.pop(x); _pick(context, ref, 'gallery'); }),
          ListTile(leading: const Icon(Icons.picture_as_pdf_outlined), title: Text(context.tr('Choose a PDF / file', 'اختار PDF / ملف')), onTap: () { Navigator.pop(x); _pick(context, ref, 'file'); }),
          ListTile(leading: const Icon(Icons.edit_note), title: Text(context.tr('Enter results by hand', 'دخّل النتائج يدويا')), onTap: () { Navigator.pop(x); Navigator.push(context, MaterialPageRoute(builder: (_) => const ReviewScreen())); }),
        ]))),
      ),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: db.d.rawQuery('SELECT r.*, (SELECT COUNT(*) FROM measures m WHERE m.report_id=r.id) AS n FROM reports r ORDER BY r.date DESC'),
        builder: (c, s) {
          if (s.hasError) return ErrorBox(s.error!);
          if (!s.hasData) return const LoadingBox();
          if (s.data!.isEmpty) {
            return EmptyState(Icons.description_outlined, c.tr('No reports yet', 'مفيش تقارير لسه'),
                c.tr('Upload a lab report (PDF, JPG, PNG). Text is read on your phone. You review and correct every value before it is saved.', 'ارفع تقرير تحاليل (PDF أو JPG أو PNG). النص بيتقرا على موبايلك. إنت بتراجع وتصحح كل قيمة قبل الحفظ.'));
          }
          return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 90), children: [
            for (final r in s.data!)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.description)),
                    title: Text('${r['title']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${dateStr(DateTime.fromMillisecondsSinceEpoch(r['date'] as int))}  •  ${r['n']} ${c.tr('values', 'قيمة')}  •  ${r['source'] ?? ''}'),
                    onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => ReportDetail(report: r))),
                  ),
                ),
              ),
          ]);
        },
      ),
    );
  }
}

class _Row {
  final name = TextEditingController(), value = TextEditingController(), unit = TextEditingController(), ref = TextEditingController();
  double confidence = 1;
  _Row();
}

/// Review/correct extracted values, then save.
class ReviewScreen extends ConsumerStatefulWidget {
  final String? path;
  const ReviewScreen({super.key, this.path});
  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  final _rows = <_Row>[];
  final _title = TextEditingController();
  DateTime _date = DateTime.now();
  bool _busy = false, _confirm = false;
  String _status = '';
  String _raw = '';
  String? _err;

  @override
  void initState() {
    super.initState();
    _title.text = widget.path == null ? '' : widget.path!.split('/').last;
    if (widget.path == null) { _rows.add(_Row()); } else { WidgetsBinding.instance.addPostFrameCallback((_) => _run()); }
  }

  Future<void> _run() async {
    setState(() { _busy = true; _status = context.tr('Reading the document on your phone...', 'بقرا المستند على موبايلك...'); });
    try {
      final r = await readDocument(widget.path!).timeout(const Duration(seconds: 90));
      _raw = r.text;
      final ex = parseReport(r.text);
      for (final e in ex) {
        final row = _Row();
        row.name.text = e.name; row.value.text = fmtNum(e.value); row.unit.text = e.unit; row.ref.text = e.refText; row.confidence = e.confidence;
        _rows.add(row);
      }
      if (ex.isEmpty) {
        _err = context.tr('No lab values were recognized. Photos should be sharp and flat, in good light. Arabic-only reports cannot be read by the on-device reader yet. You can add the values by hand.', 'ماتعرفتش على قيم تحاليل. الصورة لازم تكون واضحة ومستوية وبإضاءة كويسة. التقارير العربية بس مش بتتقرا لسه بالقارئ اللي على الجهاز. تقدر تضيف القيم بإيدك.');
        _rows.add(_Row());
      }
    } catch (e) {
      _err = context.tr('Could not read this file: $e', 'ماقدرتش أقرا الملف: $e');
      _rows.add(_Row());
    }
    if (mounted) setState(() => _busy = false);
  }

  ({double? lo, double? hi}) _range(String t) {
    final m = RegExp(r'(\d+(?:[.,]\d+)?)\s*[-–]\s*(\d+(?:[.,]\d+)?)').firstMatch(t);
    if (m != null) return (lo: double.tryParse(m.group(1)!.replaceAll(',', '.')), hi: double.tryParse(m.group(2)!.replaceAll(',', '.')));
    final l = RegExp(r'[<≤]\s*(\d+(?:[.,]\d+)?)').firstMatch(t);
    if (l != null) return (lo: null, hi: double.tryParse(l.group(1)!.replaceAll(',', '.')));
    final g = RegExp(r'[>≥]\s*(\d+(?:[.,]\d+)?)').firstMatch(t);
    if (g != null) return (lo: double.tryParse(g.group(1)!.replaceAll(',', '.')), hi: null);
    return (lo: null, hi: null);
  }

  Future<void> _save() async {
    final valid = _rows.where((r) => r.name.text.trim().isNotEmpty && double.tryParse(r.value.text.replaceAll(',', '.')) != null).toList();
    if (valid.isEmpty) { setState(() => _err = context.tr('Add at least one value with a name and a number.', 'أضف قيمة واحدة على الأقل باسم ورقم.')); return; }
    if (!_confirm) { setState(() => _err = context.tr('Please confirm you reviewed the values.', 'أكد إنك راجعت القيم.')); return; }
    final db = ref.read(dbProvider)!;
    String? stored;
    if (widget.path != null) {
      final dir = await getApplicationDocumentsDirectory();
      final d = Directory('${dir.path}/reports')..createSync(recursive: true);
      final dest = '${d.path}/${DateTime.now().millisecondsSinceEpoch}_${widget.path!.split('/').last}';
      await File(widget.path!).copy(dest);
      stored = widget.path!.split('/').last;
    }
    final id = await db.insert('reports', {'title': _title.text.trim().isEmpty ? context.tr('Lab report', 'تقرير تحاليل') : _title.text.trim(), 'date': _date.millisecondsSinceEpoch, 'source': stored ?? context.tr('manual entry', 'إدخال يدوي'), 'created': DateTime.now().millisecondsSinceEpoch, 'raw': _raw});
    for (final r in valid) {
      final rg = _range(r.ref.text);
      await db.insert('measures', {'report_id': id, 'name': r.name.text.trim(), 'value': double.parse(r.value.text.replaceAll(',', '.')), 'unit': r.unit.text.trim(), 'ref_low': rg.lo, 'ref_high': rg.hi, 'ref_text': r.ref.text.trim(), 'confidence': r.confidence, 'confirmed': 1});
    }
    ref.read(tickProvider.notifier).bump();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.tr('Review values', 'مراجعة القيم'))),
        body: _busy
            ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const CircularProgressIndicator(), const SizedBox(height: 16), Text(_status)]))
            : ListView(padding: const EdgeInsets.all(16), children: [
                FlagChip('watch', context.tr('Automatic reading can make mistakes. Check every value, unit and range against your paper report and correct what is wrong. Nothing is converted between units.', 'القراءة الآلية ممكن تغلط. راجع كل قيمة ووحدة ومدى مع التقرير الورقي وصحح الغلط. مفيش تحويل بين الوحدات.')),
                if (_err != null) Padding(padding: const EdgeInsets.only(top: 8), child: FlagChip('urgent', _err!)),
                const SizedBox(height: 12),
                TextField(controller: _title, decoration: InputDecoration(labelText: context.tr('Report title', 'عنوان التقرير'))),
                const SizedBox(height: 10),
                ListTile(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: Theme.of(context).dividerColor)), leading: const Icon(Icons.event), title: Text('${context.tr('Date of test', 'تاريخ التحليل')}: ${dateStr(_date)}'), onTap: () async {
                  final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2000), lastDate: DateTime.now());
                  if (d != null) setState(() => _date = d);
                }),
                const SizedBox(height: 12),
                for (var i = 0; i < _rows.length; i++) _rowCard(i),
                TextButton.icon(onPressed: () => setState(() => _rows.add(_Row())), icon: const Icon(Icons.add), label: Text(context.tr('Add a value', 'إضافة قيمة'))),
                CheckboxListTile(value: _confirm, onChanged: (v) => setState(() => _confirm = v ?? false), controlAffinity: ListTileControlAffinity.leading, title: Text(context.tr('I reviewed and corrected these values', 'راجعت وصححت القيم دي'))),
                const SizedBox(height: 8),
                FilledButton(onPressed: _save, child: Text(context.tr('Save report', 'حفظ التقرير'))),
              ]),
      );

  Widget _rowCard(int i) {
    final r = _rows[i];
    final conf = r.confidence;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          Row(children: [
            Expanded(child: TextField(controller: r.name, decoration: InputDecoration(labelText: context.tr('Test name', 'اسم التحليل'), isDense: true))),
            IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => setState(() => _rows.removeAt(i))),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: TextField(controller: r.value, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: context.tr('Value', 'القيمة'), isDense: true))),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: r.unit, decoration: InputDecoration(labelText: context.tr('Unit', 'الوحدة'), isDense: true))),
          ]),
          const SizedBox(height: 8),
          TextField(controller: r.ref, decoration: InputDecoration(labelText: context.tr('Reference range printed on the report (e.g. 70 - 99)', 'المدى المطبوع في التقرير (مثلا 70 - 99)'), isDense: true)),
          if (conf < 1) Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Align(alignment: AlignmentDirectional.centerStart, child: Text('${context.tr('Reading confidence', 'ثقة القراءة')}: ${(conf * 100).round()}%${conf < 0.6 ? '  ${context.tr('(check carefully)', '(راجع كويس)')}' : ''}', style: TextStyle(fontSize: 12, color: conf < 0.6 ? Brand.warn : Theme.of(context).hintColor))),
          ),
        ]),
      ),
    );
  }
}

class ReportDetail extends ConsumerWidget {
  final Map<String, Object?> report;
  const ReportDetail({super.key, required this.report});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(dbProvider)!;
    return Scaffold(
      appBar: AppBar(title: Text('${report['title']}'), actions: [
        IconButton(icon: const Icon(Icons.ios_share), tooltip: context.tr('Export summary (PDF)', 'تصدير ملخص (PDF)'), onPressed: () => _export(context, db)),
        IconButton(icon: const Icon(Icons.delete_outline), onPressed: () async {
          if (await confirmDialog(context, context.tr('Delete report?', 'حذف التقرير؟'), context.tr('Its values are deleted too.', 'القيم هتتمسح كمان.'))) {
            await db.d.delete('measures', where: 'report_id=?', whereArgs: [report['id']]);
            await db.delete('reports', report['id'] as int);
            ref.read(tickProvider.notifier).bump();
            if (context.mounted) Navigator.pop(context);
          }
        }),
      ]),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: db.all('measures', where: 'report_id=?', args: [report['id']], order: 'id ASC'),
        builder: (c, s) {
          if (!s.hasData) return const LoadingBox();
          return ListView(padding: const EdgeInsets.all(16), children: [
            Text('${dateStr(DateTime.fromMillisecondsSinceEpoch(report['date'] as int))}  •  ${report['source']}', style: TextStyle(color: Theme.of(c).hintColor)),
            const SizedBox(height: 10),
            for (final m in s.data!) _measure(c, m),
            const SizedBox(height: 8),
            FlagChip('ok', c.tr('Marked "above" or "below" only compares with the range printed on your report. It is not a diagnosis. Ask your doctor what a result means for you.', 'علامة "أعلى" أو "أقل" بتقارن بس مع المدى المطبوع في تقريرك. مش تشخيص. اسأل طبيبك المعنى بالنسبة لك.')),
          ]);
        },
      ),
    );
  }

  Widget _measure(BuildContext c, Map<String, Object?> m) {
    final e = Extracted(m['name'] as String, (m['value'] as num).toDouble(), (m['unit'] ?? '') as String, (m['ref_low'] as num?)?.toDouble(), (m['ref_high'] as num?)?.toDouble(), (m['ref_text'] ?? '') as String, (m['confidence'] as num?)?.toDouble() ?? 1);
    final st = e.status;
    final col = st == 'in' ? Brand.ok : st == 'none' ? Theme.of(c).hintColor : Brand.warn;
    final label = st == 'high' ? c.tr('Above range', 'أعلى من المدى') : st == 'low' ? c.tr('Below range', 'أقل من المدى') : st == 'in' ? c.tr('Within range', 'ضمن المدى') : c.tr('No range on report', 'مفيش مدى في التقرير');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(child: ListTile(
        title: Text(e.name, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text('${c.tr('Range', 'المدى')}: ${e.refText.isEmpty ? '-' : e.refText}  •  ${c.tr('read confidence', 'ثقة القراءة')} ${(e.confidence * 100).round()}%'),
        trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${fmtNum(e.value)} ${e.unit}', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: col)),
          Text(label, style: TextStyle(fontSize: 11.5, color: col)),
        ]),
      )),
    );
  }

  Future<void> _export(BuildContext c, Db db) async {
    final ar = c.isAr;
    final ms = await db.all('measures', where: 'report_id=?', args: [report['id']], order: 'id ASC');
    final lines = <PdfLine>[
      const PdfLine('MedSense AI', size: 40, bold: true, color: Brand.navy),
      PdfLine(ar ? 'ملخص تعليمي لتقرير تحاليل' : 'Educational summary of a lab report', size: 30, bold: true),
      PdfLine('${report['title']}  •  ${dateStr(DateTime.fromMillisecondsSinceEpoch(report['date'] as int))}  •  ${report['source']}', size: 22),
      PdfLine(ar ? 'القيم دي اتقرأت آليا من المستند وراجعها المستخدم. مقارنة "أعلى/أقل" بالمدى المطبوع في التقرير بس. مش تشخيص.' : 'Values were read automatically and reviewed by the user. "Above/below" compares only with the range printed on the report. Not a diagnosis.', size: 20, color: Brand.warn, gapBefore: 14),
    ];
    for (final m in ms) {
      final e = Extracted(m['name'] as String, (m['value'] as num).toDouble(), (m['unit'] ?? '') as String, (m['ref_low'] as num?)?.toDouble(), (m['ref_high'] as num?)?.toDouble(), (m['ref_text'] ?? '') as String, 1);
      final st = e.status;
      final lab = st == 'high' ? (ar ? 'أعلى من المدى' : 'above range') : st == 'low' ? (ar ? 'أقل من المدى' : 'below range') : st == 'in' ? (ar ? 'ضمن المدى' : 'within range') : (ar ? 'بدون مدى' : 'no range given');
      lines.add(PdfLine('${e.name}: ${fmtNum(e.value)} ${e.unit}   (${ar ? 'المدى' : 'range'} ${e.refText.isEmpty ? '-' : e.refText})  -  $lab', size: 24, gapBefore: 10, color: st == 'high' || st == 'low' ? Brand.bad : const Color(0xFF1B2433)));
    }
    lines.add(PdfLine(ar ? 'تم الإنشاء بواسطة MedSense AI. للتثقيف فقط، ولا يغني عن استشارة الطبيب.' : 'Generated by MedSense AI. For education only; it does not replace a doctor.', size: 18, gapBefore: 24, color: Colors.grey));
    final f = await buildPdf(lines: lines, rtl: ar, fileName: 'medsense_report_${report['id']}.pdf');
    await SharePlus.instance.share(ShareParams(files: [XFile(f.path)], text: 'MedSense AI'));
  }
}

class CompareScreen extends ConsumerStatefulWidget {
  const CompareScreen({super.key});
  @override
  ConsumerState<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends ConsumerState<CompareScreen> {
  String? _name;
  @override
  Widget build(BuildContext context) {
    final db = ref.watch(dbProvider)!;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Compare reports', 'مقارنة التقارير'))),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: db.d.rawQuery('SELECT m.*, r.date AS date, r.title AS title FROM measures m JOIN reports r ON r.id=m.report_id ORDER BY r.date ASC'),
        builder: (c, s) {
          if (!s.hasData) return const LoadingBox();
          final all = s.data!;
          final names = all.map((m) => m['name'] as String).toSet().toList()..sort();
          if (names.isEmpty) return EmptyState(Icons.compare_arrows, c.tr('Nothing to compare', 'مفيش حاجة للمقارنة'), c.tr('Save at least two reports containing the same test.', 'احفظ تقريرين على الأقل فيهم نفس التحليل.'));
          final sel = _name ?? names.first;
          final rows = all.where((m) => m['name'] == sel).toList();
          final units = rows.map((r) => (r['unit'] ?? '') as String).toSet();
          final refs = rows.map((r) => (r['ref_text'] ?? '') as String).where((t) => t.isNotEmpty).toSet();
          return ListView(padding: const EdgeInsets.all(16), children: [
            DropdownButtonFormField<String>(initialValue: sel, decoration: InputDecoration(labelText: c.tr('Test', 'التحليل')), items: [for (final n in names) DropdownMenuItem(value: n, child: Text(n))], onChanged: (v) => setState(() => _name = v)),
            const SizedBox(height: 12),
            if (units.length > 1) FlagChip('watch', c.tr('These results use different units (${units.join(', ')}). They are listed but not plotted or compared, because units are never converted automatically.', 'النتايج دي بوحدات مختلفة (${units.join(', ')}). معروضة لكن مش مرسومة ولا متقارنة لأن الوحدات مابتتحولش تلقائيا.'))
            else if (rows.length >= 2) Card(child: Padding(padding: const EdgeInsets.fromLTRB(8, 16, 16, 8), child: SizedBox(height: 200, child: LineChart(LineChartData(
              lineBarsData: [LineChartBarData(spots: [for (final r in rows) FlSpot((r['date'] as int).toDouble(), (r['value'] as num).toDouble())], isCurved: false, color: Brand.blue, barWidth: 3)],
              gridData: const FlGridData(drawVerticalLine: false), borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)), rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)), leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40)), bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false))),
            ))))),
            if (refs.length > 1 && units.length <= 1) Padding(padding: const EdgeInsets.only(top: 8), child: FlagChip('watch', c.tr('The printed reference ranges differ between reports (${refs.join(' | ')}). Different labs use different ranges, so compare values with care.', 'المدى المرجعي المطبوع مختلف بين التقارير (${refs.join(' | ')}). المعامل بتختلف في المدى، فقارن القيم بحذر.'))),
            const SizedBox(height: 8),
            for (final r in rows)
              Card(child: ListTile(title: Text('${fmtNum((r['value'] as num))} ${r['unit'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w800)), subtitle: Text('${dateStr(DateTime.fromMillisecondsSinceEpoch(r['date'] as int))}  •  ${r['title']}'), trailing: Text('${r['ref_text'] ?? ''}'))),
          ]);
        },
      ),
    );
  }
}
