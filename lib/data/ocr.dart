import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

const maxBytes = 15 * 1024 * 1024;
const okExt = ['pdf', 'jpg', 'jpeg', 'png'];

class OcrResult {
  final String text;
  final String method;
  OcrResult(this.text, this.method);
}

/// On-device OCR (Google ML Kit, Latin script) and PDF text extraction (PDFium). Nothing is uploaded.
Future<OcrResult> readDocument(String path) async {
  final ext = path.split('.').last.toLowerCase();
  if (ext == 'pdf') {
    await pdfrxFlutterInitialize();
    final doc = await PdfDocument.openFile(path);
    try {
      final sb = StringBuffer();
      final pages = doc.pages.length > 8 ? doc.pages.sublist(0, 8) : doc.pages;
      for (final p in pages) {
        final t = await p.loadText();
        if (t != null) sb.writeln(t.fullText);
      }
      final embedded = sb.toString();
      if (RegExp(r'\d').allMatches(embedded).length > 8) return OcrResult(embedded, 'pdf-text');
      // Scanned PDF: render pages and run OCR.
      final out = StringBuffer();
      for (final p in pages) {
        final img = await p.render(fullWidth: p.width * 2.5, fullHeight: p.height * 2.5);
        if (img == null) continue;
        final png = await _toPng(img);
        out.writeln(await _ocrBytes(png));
        img.dispose();
      }
      return OcrResult(out.toString(), 'pdf-ocr');
    } finally {
      await doc.dispose();
    }
  }
  final rec = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final r = await rec.processImage(InputImage.fromFilePath(path));
    return OcrResult(_lines(r), 'image-ocr');
  } finally {
    await rec.close();
  }
}

String _lines(RecognizedText r) {
  final sb = StringBuffer();
  for (final b in r.blocks) {
    for (final l in b.lines) { sb.writeln(l.text); }
  }
  return sb.toString();
}

Future<Uint8List> _toPng(PdfImage img) async {
  final buf = await ui.ImmutableBuffer.fromUint8List(img.pixels);
  final desc = ui.ImageDescriptor.raw(buf, width: img.width, height: img.height, pixelFormat: ui.PixelFormat.bgra8888);
  final codec = await desc.instantiateCodec();
  final frame = await codec.getNextFrame();
  final bd = await frame.image.toByteData(format: ui.ImageByteFormat.png);
  return bd!.buffer.asUint8List();
}

Future<String> _ocrBytes(Uint8List png) async {
  final dir = await getTemporaryDirectory();
  final f = File('${dir.path}/ocr_${DateTime.now().microsecondsSinceEpoch}.png');
  await f.writeAsBytes(png);
  final rec = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    return _lines(await rec.processImage(InputImage.fromFilePath(f.path)));
  } finally {
    await rec.close();
    await f.delete();
  }
}
