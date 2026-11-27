import 'package:flutter/material.dart';

/// Inline bilingual strings: context.tr('English', 'العربية').
extension Tr on BuildContext {
  bool get isAr => Localizations.localeOf(this).languageCode == 'ar';
  String tr(String en, String ar) => isAr ? ar : en;
}

String fmtNum(num v) {
  if (v == v.roundToDouble()) return v.toInt().toString();
  return v.toStringAsFixed(1);
}
