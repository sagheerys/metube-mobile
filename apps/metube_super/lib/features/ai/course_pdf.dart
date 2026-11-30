import 'dart:typed_data';
import 'dart:ui' show Color, TextDirection;

import 'package:mt_ai/mt_ai.dart' show CourseBlock;
import 'package:mt_ui/mt_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../reading/reading_export.dart' show withoutMarks;
import '../reading/reading_pdf.dart';

/// **A course document as a PDF**, on A4 and in the day palette (paper is
/// light): the title and [meta], then each block under its heading with
/// its moments as links, and [footer] last. Each block keeps its own
/// direction, as the reading room's article does.
Future<Uint8List> coursePdfOf({
  required ReadingFonts fonts,
  required String title,
  required String meta,
  required List<CourseBlock> blocks,
  required List<String> footer,
  required TextDirection fallback,
}) {
  title = withoutMarks(title);
  meta = withoutMarks(meta);
  final palette = MTPalette.superDay;
  final ink = _colour(palette.ink);
  final quiet = _colour(palette.ink3);
  final accent = _colour(palette.accentInk);
  pw.TextDirection direction(String text) =>
      mtTextDirectionOf(text, fallback) == TextDirection.rtl
      ? pw.TextDirection.rtl
      : pw.TextDirection.ltr;
  pw.TextStyle styleFor(String text, double size, PdfColor colour) {
    final (:font, fallback: others) = readingFontFor(fonts, direction(text));
    return pw.TextStyle(
      font: font,
      fontFallback: others,
      fontSize: size,
      color: colour,
    );
  }

  pw.Widget line(String text, double size, PdfColor colour) => pw.Text(
    text,
    textDirection: direction(text),
    style: styleFor(text, size, colour),
  );

  final doc = pw.Document(title: title);
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.symmetric(horizontal: 56, vertical: 48),
      theme: pw.ThemeData.withFont(base: fonts.latin),
      textDirection: direction(title),
      footer: (context) => pw.Align(
        alignment: pw.Alignment.center,
        child: pw.Text(
          '${context.pageNumber} / ${context.pagesCount}',
          style: pw.TextStyle(fontSize: 8, color: quiet),
        ),
      ),
      build: (context) => [
        pw.Text(
          title,
          textDirection: direction(title),
          style: pw.TextStyle(
            font: fonts.title,
            fontFallback: [fonts.latin],
            fontSize: 18,
            color: ink,
          ),
        ),
        pw.SizedBox(height: 6),
        line(meta, 9, quiet),
        pw.Divider(color: quiet, thickness: 0.4, height: 24),
        for (final block in blocks)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 12),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                if (block.heading case final h?) ...[
                  line(withoutMarks(h), 13, ink),
                  pw.SizedBox(height: 3),
                ],
                line(withoutMarks(block.text), 11, ink),
                for (final link in block.links)
                  pw.UrlLink(
                    destination: link.url,
                    child: line(withoutMarks(link.label), 9, accent),
                  ),
              ],
            ),
          ),
        if (footer.isNotEmpty) ...[
          pw.Divider(color: quiet, thickness: 0.4, height: 24),
          for (final f in footer) line(withoutMarks(f), 8, quiet),
        ],
      ],
    ),
  );
  return doc.save();
}

PdfColor _colour(Color c) => PdfColor.fromInt(c.toARGB32());
