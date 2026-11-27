import 'knowledge.dart';
import 'rules.dart';
import 'db.dart';

/// Rule-based educational assistant. It is NOT a language model: it answers from a
/// reviewed glossary and from the user's own saved records, and says so when it cannot answer.
class Reply {
  final String text;
  final bool urgent;
  const Reply(this.text, {this.urgent = false});
}

final _urgentEn = RegExp(
    r"chest pain|can'?t breathe|cannot breathe|trouble breathing|difficulty breathing|shortness of breath|stroke|face droop|slurred speech|unconscious|fainted|seizure|severe bleeding|bleeding heavily|overdose|suicid|kill myself|want to die|poison|anaphyla|swollen tongue|severe allergic|worst headache",
    caseSensitive: false);
final _urgentAr = RegExp(
    r'ألم في الصدر|الم في الصدر|وجع في الصدر|ضيق نفس|ضيق في التنفس|مش قادر اتنفس|مش قادر أتنفس|جلطة|سكتة|إغماء|اغماء|فقدان الوعي|تشنج|نزيف شديد|نزيف حاد|جرعة زائدة|انتحار|اقتل نفسي|عايز اموت|عايز أموت|تسمم|حساسية شديدة|أسوأ صداع|اسوأ صداع');

bool looksUrgent(String q) => _urgentEn.hasMatch(q) || _urgentAr.hasMatch(q);

const _disEn = '\n\nThis is general education, not a diagnosis. Your doctor knows your full situation.';
const _disAr = '\n\nده معلومات عامة للتثقيف مش تشخيص. طبيبك هو اللي عارف حالتك كاملة.';

Future<Reply> answer(String q, bool ar, Db? db) async {
  final low = norm(q);
  if (looksUrgent(q)) {
    return Reply(
        ar
            ? 'ده ممكن يكون موقف طارئ. اتصل بالإسعاف فورا على 123 في مصر (أو رقم الطوارئ المحلي لو برا مصر)، أو اطلب من حد جنبك يوصلك أقرب طوارئ. ماتستناش رد من التطبيق. التطبيق مش بيتصل بأي حد تلقائيا.\n\nلو في أفكار لإيذاء نفسك، كلم شخص تثق فيه حالا أو اتصل بالطوارئ.'
            : 'This could be an emergency. Call an ambulance now: 123 in Egypt (or your local emergency number elsewhere), or ask someone nearby to take you to the closest emergency department. Do not wait for a reply here. This app does not contact anyone automatically.\n\nIf you are thinking of harming yourself, tell someone you trust right now or call emergency services.',
        urgent: true);
  }
  // Own data
  final own = RegExp(r'(my|latest|last|آخر|اخر|قراءتي|قراءاتي|سجلي|my last)').hasMatch(low);
  if (own && db != null) {
    for (final t in recordTypes) {
      final keys = {
        'bp': ['blood pressure', 'bp', 'ضغط'],
        'hr': ['heart rate', 'pulse', 'نبض'],
        'temp': ['temperature', 'temp', 'حرارة'],
        'glucose': ['glucose', 'sugar', 'سكر'],
        'weight': ['weight', 'وزن'],
        'sleep': ['sleep', 'نوم'],
      }[t.id];
      if (keys == null || !keys.any((k) => low.contains(norm(k)))) continue;
      final rows = await db.all('records', where: 'type=?', args: [t.id], order: 'at DESC', limit: 3);
      if (rows.isEmpty) {
        return Reply(ar ? 'مفيش قراءات ${t.ar} محفوظة عندك لسه. تقدر تضيف من تبويب السجلات.' : 'You have no saved ${t.en.toLowerCase()} records yet. You can add one in the Records tab.');
      }
      final b = StringBuffer(ar ? 'آخر قراءات ${t.ar} المحفوظة عندك:\n' : 'Your latest saved ${t.en.toLowerCase()} records:\n');
      for (final r in rows) {
        final at = DateTime.fromMillisecondsSinceEpoch(r['at'] as int);
        final v1 = (r['v1'] as num).toDouble();
        final v2 = (r['v2'] as num?)?.toDouble();
        final val = v2 != null ? '${fmt(v1)}/${fmt(v2)}' : fmt(v1);
        b.writeln('• $val ${r['unit'] ?? ''}  (${at.year}-${two(at.month)}-${two(at.day)} ${two(at.hour)}:${two(at.minute)})');
      }
      final f = flagFor(t.id, (rows.first['v1'] as num).toDouble(), (rows.first['v2'] as num?)?.toDouble(), (rows.first['unit'] ?? '') as String);
      if (f != null) b.write('\n${ar ? f.ar : f.en}');
      b.write(ar ? _disAr : _disEn);
      return Reply(b.toString());
    }
  }
  // Questions for doctor
  if (RegExp(r'(question|ask my doctor|ask the doctor|prepare|اسأل|أسأل|أسئلة|اسئلة|الدكتور|الطبيب)').hasMatch(low) &&
      RegExp(r'(question|أسئلة|اسئلة|اسأل|أسأل|prepare)').hasMatch(low)) {
    final term = findTerm(q);
    final topic = term == null ? null : (ar ? term.ar : term.en);
    final qs = ar
        ? ['إيه اللي بتدل عليه النتيجة دي في حالتي؟', 'هل محتاج تحاليل أو فحوصات إضافية؟ وليه؟', 'إيه اللي أقدر أعمله في نمط حياتي؟', 'امتى أعيد التحليل أو المتابعة؟', 'إيه الأعراض اللي لو ظهرت أرجعلك بسرعة؟', 'هل أدويتي الحالية ليها علاقة؟']
        : ['What does this result mean in my case?', 'Do I need more tests, and why?', 'What can I change in my daily habits?', 'When should I repeat the test or follow up?', 'Which symptoms mean I should come back sooner?', 'Could any of my current medicines be related?'];
    return Reply('${ar ? 'أسئلة مقترحة تسألها للدكتور' : 'Questions you could ask your doctor'}${topic != null ? ' ($topic)' : ''}:\n${qs.map((e) => '• $e').join('\n')}');
  }
  // Glossary
  final term = findTerm(q);
  if (term != null) {
    final b = StringBuffer();
    b.writeln(ar ? term.ar : term.en);
    b.writeln(ar ? term.whatAr : term.whatEn);
    if (term.typical.isNotEmpty) {
      b.writeln(ar
          ? '\nالمدى الشائع للبالغين: ${term.typical}${term.unit.isEmpty ? '' : ' (${term.unit})'}. المعامل بتختلف، فالمدى المكتوب في تقريرك هو اللي يتعمل بيه.'
          : '\nTypical adult range: ${term.typical}${term.unit.isEmpty ? '' : ' (${term.unit})'}. Laboratories differ, so the range printed on your own report is the one that applies.');
    }
    final hi = ar ? term.highAr : term.highEn, lo = ar ? term.lowAr : term.lowEn;
    if (hi.isNotEmpty) b.writeln('\n${ar ? 'لو أعلى من المدى' : 'If above range'}: $hi');
    if (lo.isNotEmpty) b.writeln('\n${ar ? 'لو أقل من المدى' : 'If below range'}: $lo');
    b.write(ar ? _disAr : _disEn);
    return Reply(b.toString());
  }
  if (RegExp(r'(cbc|complete blood|صورة دم|صوره دم)').hasMatch(low)) {
    return Reply(ar
        ? 'صورة الدم الكاملة (CBC) بتقيس الهيموجلوبين وكرات الدم البيضاء والحمراء والصفائح وقيم تانية. اسألني عن أي بند منهم بالاسم.$_disAr'
        : 'A complete blood count (CBC) measures hemoglobin, white and red blood cells, platelets and related values. Ask me about any one of them by name.$_disEn');
  }
  if (RegExp(r'(normal range|reference range|المدى الطبيعي|المعدل الطبيعي|ايه الطبيعي)').hasMatch(low)) {
    return Reply(ar
        ? 'المدى المرجعي هو الحدود اللي المعمل بيعتبرها شائعة عند ناس أصحاء. بيختلف من معمل لمعمل ومن عمر وجنس لتاني. قيمة برا المدى مش معناها مرض بالضرورة، وقيمة جواه مش بتنفي مشكلة. اتكلم مع طبيبك عن نتيجتك.'
        : 'A reference range is the span that a lab found common in healthy people. It differs between labs, ages and sexes. A value outside it does not automatically mean disease, and a value inside it does not rule a problem out. Talk with your doctor about your result.');
  }
  return Reply(ar
      ? 'مش لاقي معلومة موثوقة عن ده في قاعدة بياناتي، ومش هخمن. تقدر تسألني عن: تحليل بالاسم (هيموجلوبين، سكر، TSH، كوليسترول...)، فحص (رنين، سونار...)، آخر قراءاتك المحفوظة، أو "أسئلة أسألها للدكتور". للأمور الطبية الخاصة بيك كلم طبيب.'
      : 'I could not find reliable information on that in my reference list, and I will not guess. You can ask about a test by name (hemoglobin, glucose, TSH, cholesterol...), a procedure (MRI, ultrasound...), your latest saved readings, or "questions to ask my doctor". For anything specific to you, talk to a clinician.');
}

String two(int n) => n.toString().padLeft(2, '0');
String fmt(num v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
