import 'package:flutter_test/flutter_test.dart';
import 'package:medsense_ai/data/assistant.dart';
import 'package:medsense_ai/data/parser.dart';
import 'package:medsense_ai/data/rules.dart';

void main() {
  test('parser reads name, value, unit and printed range', () {
    final r = parseReport('Hemoglobin 13.5 g/dL 12.0 - 16.0\nGlucose 130 mg/dL 70 - 99');
    expect(r.length, greaterThanOrEqualTo(2));
    final g = r.firstWhere((e) => e.name.toLowerCase().contains('glucose'));
    expect(g.value, 130);
    expect(g.status, 'high');
  });

  test('status uses only the printed range', () {
    expect(Extracted('x', 5, '', null, null, '', 1).status, 'none');
    expect(Extracted('x', 5, '', 1, 10, '1-10', 1).status, 'in');
    expect(Extracted('x', 0.5, '', 1, 10, '1-10', 1).status, 'low');
  });

  test('bmi', () {
    expect(bmi(70, 175).toStringAsFixed(1), '22.9');
    expect(bmiBand(22.9, false), 'Normal range');
  });

  test('urgent symptoms are detected in English and Arabic', () {
    expect(looksUrgent('I have chest pain'), isTrue);
    expect(looksUrgent('عندي ألم في الصدر'), isTrue);
    expect(looksUrgent('what is HbA1c'), isFalse);
  });

  test('assistant explains a term and does not diagnose', () async {
    final r = await answer('what is HbA1c', false, null);
    expect(r.urgent, isFalse);
    expect(r.text.toLowerCase(), contains('not a diagnosis'));
  });

  test('assistant sends urgent cases to emergency number', () async {
    final r = await answer('I cannot breathe', false, null);
    expect(r.urgent, isTrue);
    expect(r.text, contains('123'));
  });
}
