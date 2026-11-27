import 'knowledge.dart';

class Extracted {
  String name;
  double value;
  String unit;
  double? low, high;
  String refText;
  double confidence;
  Extracted(this.name, this.value, this.unit, this.low, this.high, this.refText, this.confidence);

  /// 'low' | 'high' | 'in' | 'none'. Only uses the range printed on the report.
  String get status {
    if (low != null && value < low!) return 'low';
    if (high != null && value > high!) return 'high';
    if (low != null || high != null) return 'in';
    return 'none';
  }
}

final _num = r'[<>]?\s?\d+(?:[.,]\d+)?';
final _line = RegExp(r'^\s*([A-Za-z\u0600-\u06FF][A-Za-z\u0600-\u06FF0-9 .%/()\-,]{1,45}?)\s*[:\-]?\s+(' + _num + r')\s*([A-Za-zµμ%/^*.0-9]{0,14}(?:/[A-Za-zµμ0-9^*.]+)?)?\s*(.*)$');
final _range = RegExp(r'(\d+(?:[.,]\d+)?)\s*(?:-|–|to|إلى)\s*(\d+(?:[.,]\d+)?)');
final _lt = RegExp(r'[<≤]\s*(\d+(?:[.,]\d+)?)');
final _gt = RegExp(r'[>≥]\s*(\d+(?:[.,]\d+)?)');

double _d(String s) => double.parse(s.replaceAll(',', '.').replaceAll(RegExp(r'[<>\s]'), ''));

const _skip = ['page', 'date', 'phone', 'tel', 'fax', 'age', 'id', 'no', 'ref', 'dr', 'tel.', 'sample', 'patient', 'year', 'report'];

/// Pulls "name value unit (range)" lines out of OCR text. Never converts units.
List<Extracted> parseReport(String text) {
  final out = <Extracted>[];
  for (final raw in text.split(RegExp(r'[\r\n]+'))) {
    final l = raw.trim();
    if (l.length < 4) continue;
    final m = _line.firstMatch(l);
    if (m == null) continue;
    final name = m.group(1)!.trim();
    final lname = name.toLowerCase();
    if (_skip.any((s) => lname == s || lname.startsWith('$s ') || lname.startsWith('$s:'))) continue;
    final valueText = m.group(2)!;
    final value = _d(valueText);
    var unit = (m.group(3) ?? '').trim();
    final rest = (m.group(4) ?? '');
    if (RegExp(r'^\d+$').hasMatch(unit)) unit = '';
    final known = findTerm(name);
    double? lo, hi;
    var refText = '';
    final rm = _range.firstMatch(rest);
    if (rm != null) {
      lo = _d(rm.group(1)!);
      hi = _d(rm.group(2)!);
      refText = '${rm.group(1)} - ${rm.group(2)}';
    } else {
      final l1 = _lt.firstMatch(rest), g1 = _gt.firstMatch(rest);
      if (l1 != null) { hi = _d(l1.group(1)!); refText = '< ${l1.group(1)}'; }
      if (g1 != null) { lo = _d(g1.group(1)!); refText = '> ${g1.group(1)}'; }
    }
    // Without a known test name and without a range, a random "word number" is likely noise.
    if (known == null && lo == null && hi == null) continue;
    var conf = 0.35;
    if (known != null) conf += 0.3;
    if (unit.isNotEmpty) conf += 0.15;
    if (lo != null || hi != null) conf += 0.2;
    final display = known != null ? known.en : name;
    out.add(Extracted(display, value, unit, lo, hi, refText, conf.clamp(0, 0.98)));
  }
  return out;
}
