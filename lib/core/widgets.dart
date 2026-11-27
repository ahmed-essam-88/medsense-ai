import 'package:flutter/material.dart';
import 'theme.dart';
import 'i18n.dart';

class Section extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;
  const Section(this.title, this.child, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
          child: Row(children: [
            Expanded(child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
            if (trailing != null) trailing!,
          ]),
        ),
        child,
      ]);
}

class Pad extends StatelessWidget {
  final Widget child;
  const Pad(this.child, {super.key});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.all(16), child: child);
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, body;
  final Widget? action;
  const EmptyState(this.icon, this.title, this.body, {super.key, this.action});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 84, height: 84,
              decoration: BoxDecoration(color: Brand.cyan.withValues(alpha: 0.18), shape: BoxShape.circle),
              child: Icon(icon, size: 40, color: Theme.of(context).colorScheme.primary),
            ),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800), textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(body, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).hintColor)),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ]),
        ),
      );
}

class Disclaimer extends StatelessWidget {
  const Disclaimer({super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Brand.warn.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.info_outline, size: 20, color: Brand.warn),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.tr('Educational information only. MedSense AI does not diagnose, prescribe, or replace a doctor. In an emergency call 123 (Egypt) or your local emergency number.',
                  'معلومات تثقيفية فقط. MedSense AI لا يشخص ولا يصف علاجا ولا يغني عن الطبيب. في الطوارئ اتصل بـ 123 (مصر) أو رقم الطوارئ المحلي.'),
              style: const TextStyle(fontSize: 12.5, height: 1.4),
            ),
          ),
        ]),
      );
}

class FlagChip extends StatelessWidget {
  final String level, text;
  const FlagChip(this.level, this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = level == 'urgent' ? Brand.bad : level == 'watch' ? Brand.warn : Brand.ok;
    final i = level == 'urgent' ? Icons.warning_amber_rounded : level == 'watch' ? Icons.visibility_outlined : Icons.check_circle_outline;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(i, size: 18, color: c), const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 13, height: 1.35))),
      ]),
    );
  }
}

class LoadingBox extends StatelessWidget {
  const LoadingBox({super.key});
  @override
  Widget build(BuildContext context) => const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()));
}

class ErrorBox extends StatelessWidget {
  final Object error;
  const ErrorBox(this.error, {super.key});
  @override
  Widget build(BuildContext context) => EmptyState(Icons.error_outline, context.tr('Something went wrong', 'حصلت مشكلة'), '$error');
}

Future<bool> confirmDialog(BuildContext c, String title, String body, {String? ok}) async {
  final r = await showDialog<bool>(
    context: c,
    builder: (x) => AlertDialog(
      title: Text(title), content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(x, false), child: Text(c.tr('Cancel', 'إلغاء'))),
        FilledButton(onPressed: () => Navigator.pop(x, true), child: Text(ok ?? c.tr('Confirm', 'تأكيد'))),
      ],
    ),
  );
  return r ?? false;
}

void snack(BuildContext c, String m) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

String dateStr(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String timeStr(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
String dtStr(DateTime d) => '${dateStr(d)}  ${timeStr(d)}';

Future<DateTime?> pickDateTime(BuildContext c, DateTime initial, {bool future = false}) async {
  final d = await showDatePicker(
    context: c, initialDate: initial,
    firstDate: future ? DateTime.now().subtract(const Duration(days: 1)) : DateTime(2000),
    lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
  );
  if (d == null || !c.mounted) return null;
  final t = await showTimePicker(context: c, initialTime: TimeOfDay.fromDateTime(initial));
  if (t == null) return null;
  return DateTime(d.year, d.month, d.day, t.hour, t.minute);
}
