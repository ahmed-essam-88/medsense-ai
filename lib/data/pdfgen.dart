import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';

/// PDF built from rendered pages so Arabic text is shaped correctly
/// (the PDF library itself cannot shape Arabic). Text in the PDF is therefore not selectable.
class PdfLine {
  final String text;
  final double size;
  final bool bold;
  final Color color;
  final double gapBefore;
  final List<double>? series; // draws a small line chart instead of text
  final Color? bg;
  const PdfLine(this.text, {this.size = 26, this.bold = false, this.color = const Color(0xFF1B2433), this.gapBefore = 8, this.series, this.bg});
}

const _w = 1240.0, _h = 1754.0, _m = 90.0;

Future<File> buildPdf({required List<PdfLine> lines, required bool rtl, required String fileName}) async {
  final pages = <Uint8List>[];
  var recorder = ui.PictureRecorder();
  var canvas = Canvas(recorder);
  canvas.drawRect(const Rect.fromLTWH(0, 0, _w, _h), Paint()..color = Colors.white);
  var y = _m;
  Future<void> flush() async {
    final pic = recorder.endRecording();
    final img = await pic.toImage(_w.toInt(), _h.toInt());
    final bd = await img.toByteData(format: ui.ImageByteFormat.png);
    pages.add(bd!.buffer.asUint8List());
    recorder = ui.PictureRecorder();
    canvas = Canvas(recorder);
    canvas.drawRect(const Rect.fromLTWH(0, 0, _w, _h), Paint()..color = Colors.white);
    y = _m;
  }

  for (final l in lines) {
    if (l.series != null) {
      const ch = 180.0;
      if (y + l.gapBefore + ch > _h - _m) await flush();
      y += l.gapBefore;
      final r = Rect.fromLTWH(_m, y, _w - 2 * _m, ch);
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(12)), Paint()..color = const Color(0xFFF1F5FB));
      final s = l.series!;
      if (s.length >= 2) {
        final mn = s.reduce((a, b) => a < b ? a : b), mx = s.reduce((a, b) => a > b ? a : b);
        final span = (mx - mn) == 0 ? 1 : (mx - mn);
        final p = Path();
        for (var i = 0; i < s.length; i++) {
          final x = r.left + 20 + (r.width - 40) * i / (s.length - 1);
          final yy = r.bottom - 20 - (r.height - 40) * (s[i] - mn) / span;
          i == 0 ? p.moveTo(x, yy) : p.lineTo(x, yy);
        }
        canvas.drawPath(p, Paint()..color = const Color(0xFF1363C6)..style = PaintingStyle.stroke..strokeWidth = 4);
      }
      y += ch;
      continue;
    }
    final tp = TextPainter(
      text: TextSpan(text: l.text, style: TextStyle(fontFamily: 'Tajawal', fontSize: l.size, fontWeight: l.bold ? FontWeight.w800 : FontWeight.w400, color: l.color, height: 1.35)),
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      textAlign: rtl ? TextAlign.right : TextAlign.left,
    )..layout(maxWidth: _w - 2 * _m);
    if (y + l.gapBefore + tp.height > _h - _m) await flush();
    y += l.gapBefore;
    if (l.bg != null) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(_m - 12, y - 6, _w - 2 * _m + 24, tp.height + 12), const Radius.circular(10)), Paint()..color = l.bg!);
    }
    tp.paint(canvas, Offset(_m, y));
    y += tp.height;
  }
  await flush();
  final doc = pw.Document();
  for (final b in pages) {
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: pw.EdgeInsets.zero,
      build: (c) => pw.Image(pw.MemoryImage(b), fit: pw.BoxFit.fill),
    ));
  }
  final dir = await getTemporaryDirectory();
  final f = File('${dir.path}/$fileName');
  await f.writeAsBytes(await doc.save());
  return f;
}
