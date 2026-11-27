/// Record types, units and general-adult flag rules.
/// Flags are statistical "unusual value" markers, never a diagnosis.
class RType {
  final String id, en, ar, unit;
  final bool dual; // two values (blood pressure)
  final double min, max; // plausibility limits for validation
  final List<String> units;
  const RType(this.id, this.en, this.ar, this.unit, this.min, this.max, {this.dual = false, this.units = const []});
}

const recordTypes = <RType>[
  RType('bp', 'Blood pressure', 'ضغط الدم', 'mmHg', 30, 300, dual: true),
  RType('hr', 'Heart rate', 'معدل ضربات القلب', 'bpm', 20, 250),
  RType('temp', 'Body temperature', 'درجة حرارة الجسم', '°C', 30, 45, units: ['°C', '°F']),
  RType('glucose', 'Blood glucose', 'سكر الدم', 'mg/dL', 10, 900, units: ['mg/dL', 'mmol/L']),
  RType('weight', 'Weight', 'الوزن', 'kg', 2, 400),
  RType('sleep', 'Sleep duration', 'مدة النوم', 'h', 0, 24),
  RType('activity', 'Physical activity', 'النشاط البدني', 'min', 0, 1440),
  RType('spo2', 'Oxygen saturation (from your own device)', 'تشبع الأكسجين (من جهازك)', '%', 50, 100),
  RType('custom', 'Other measurement', 'قياس آخر', '', -100000, 100000),
];

RType typeOf(String id) => recordTypes.firstWhere((t) => t.id == id, orElse: () => recordTypes.last);

class Flag {
  final String level; // ok | watch | urgent
  final String en, ar;
  const Flag(this.level, this.en, this.ar);
}

Flag? flagFor(String type, double v1, double? v2, String unit) {
  switch (type) {
    case 'bp':
      final s = v1, d = v2 ?? 0;
      if (s >= 180 || d >= 120) {
        return const Flag('urgent', 'Very high reading. If you have symptoms such as chest pain, severe headache or weakness, seek emergency care. Otherwise re-measure after resting and contact a doctor.',
            'قراءة مرتفعة جدا. لو معاك أعراض زي ألم الصدر أو صداع شديد أو ضعف اطلب الطوارئ. غير كده أعد القياس بعد راحة وكلم طبيب.');
      }
      if (s >= 140 || d >= 90) return const Flag('watch', 'Above 140/90 (general adult threshold). Re-measure at rest and discuss with a doctor.', 'أعلى من 140/90 (حد عام للبالغين). أعد القياس وأنت مرتاح وناقش الطبيب.');
      if (s < 90 || d < 60) return const Flag('watch', 'Below 90/60 (general adult threshold). If you feel dizzy or faint, tell a doctor.', 'أقل من 90/60 (حد عام للبالغين). لو عندك دوخة أو إغماء كلم طبيب.');
      return const Flag('ok', 'Within the general adult range.', 'ضمن المدى العام للبالغين.');
    case 'hr':
      if (v1 > 100) return const Flag('watch', 'Above 100 bpm at rest is unusual. Exercise, fever, caffeine or stress can raise it.', 'أعلى من 100 نبضة/دقيقة في الراحة غير معتاد. الرياضة والحمى والكافيين والتوتر ممكن ترفعه.');
      if (v1 < 50) return const Flag('watch', 'Below 50 bpm is unusual unless you are very fit. Tell a doctor if you feel dizzy or faint.', 'أقل من 50 غير معتاد إلا لو رياضي جدا. كلم طبيب لو عندك دوخة أو إغماء.');
      return const Flag('ok', 'Within the common resting range (50 to 100).', 'ضمن المدى الشائع في الراحة (50 إلى 100).');
    case 'temp':
      final c = unit == '°F' ? (v1 - 32) * 5 / 9 : v1;
      if (c >= 39.5) return const Flag('urgent', 'High fever. Contact a doctor, especially for children, older adults or if it lasts.', 'حمى عالية. كلم طبيب خصوصا للأطفال وكبار السن أو لو استمرت.');
      if (c >= 38) return const Flag('watch', 'Fever (38 °C or above).', 'حمى (38 درجة أو أعلى).');
      if (c <= 35) return const Flag('watch', 'Low temperature (35 °C or below). Re-measure.', 'حرارة منخفضة (35 أو أقل). أعد القياس.');
      return const Flag('ok', 'Within the usual range.', 'ضمن المدى المعتاد.');
    case 'glucose':
      final mg = unit == 'mmol/L' ? v1 * 18.0 : v1;
      if (mg < 70) return const Flag('watch', 'Below 70 mg/dL can be low blood sugar. Follow the plan your doctor gave you.', 'أقل من 70 مجم/ديسيلتر ممكن يكون هبوط سكر. اتبع خطة طبيبك.');
      if (mg >= 250) return const Flag('urgent', 'Very high reading. Contact your doctor today; seek urgent care if you feel unwell.', 'قراءة مرتفعة جدا. كلم طبيبك اليوم، واطلب الطوارئ لو تعبان.');
      if (mg >= 180) return const Flag('watch', 'High reading (180 mg/dL or above). Meaning depends on when you last ate.', 'قراءة مرتفعة (180 أو أعلى). المعنى بيعتمد على آخر أكلة.');
      return const Flag('ok', 'No general flag. How to read glucose depends on fasting or after eating.', 'مفيش تنبيه عام. تفسير السكر بيعتمد على الصيام أو بعد الأكل.');
    case 'spo2':
      if (v1 < 90) return const Flag('urgent', 'Below 90% can be serious. If you have breathing difficulty seek urgent care. Home devices can be inaccurate.', 'أقل من 90% ممكن يكون خطير. لو عندك صعوبة تنفس اطلب الطوارئ. أجهزة البيت ممكن تكون غير دقيقة.');
      if (v1 < 94) return const Flag('watch', 'Below 94% is lower than usual. Re-measure with warm hands and tell a doctor if it stays low.', 'أقل من 94% أقل من المعتاد. أعد القياس ويدك دافئة وكلم طبيب لو فضل منخفض.');
      return const Flag('ok', 'Within the usual range.', 'ضمن المدى المعتاد.');
    case 'sleep':
      if (v1 < 5) return const Flag('watch', 'Under 5 hours. Most adults do best with 7 to 9.', 'أقل من 5 ساعات. معظم البالغين محتاجين من 7 إلى 9.');
      return null;
  }
  return null;
}

/// Body mass index (weight kg, height cm).
double bmi(double kg, double cm) => kg / ((cm / 100) * (cm / 100));
String bmiBand(double b, bool ar) {
  if (b < 18.5) return ar ? 'نقص وزن' : 'Underweight';
  if (b < 25) return ar ? 'وزن طبيعي' : 'Normal range';
  if (b < 30) return ar ? 'زيادة وزن' : 'Overweight';
  return ar ? 'سمنة' : 'Obesity range';
}
