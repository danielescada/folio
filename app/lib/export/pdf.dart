part of 'publication.dart';

// Load assets on the platform isolate. Shaping and pagination happen in a
// worker. Static bold instances keep the PDF independent of variable axes.
const _faces = [
  'EBGaramond-Regular-Variable',
  'EBGaramond-Bold',
  'EBGaramond-Italic-Variable',
  'EBGaramond-BoldItalic',
  'IBMPlexMono-Regular',
];
Future<List<ByteData>> _loadFaces() async => [
  for (final face in _faces) await rootBundle.load('assets/fonts/$face.ttf'),
];
Future<Uint8List> _pdf(
  Publication book,
  String author,
  String size,
  List<ByteData> fonts,
) async {
  final type = fonts.map(pw.Font.ttf).toList();
  final theme = pw.ThemeData.withFont(
    base: type[0],
    bold: type[1],
    italic: type[2],
    boldItalic: type[3],
    fontFallback: [type[4]],
  );
  final page = switch (size) {
    'A5' => PdfPageFormat.a5,
    '14 × 21 cm' => const PdfPageFormat(
      140 * PdfPageFormat.mm,
      210 * PdfPageFormat.mm,
    ),
    _ => PdfPageFormat.a4,
  };
  final margin = page.width > 500 ? 68.0 : 43.0;
  final doc = pw.Document(
    theme: theme,
    title: book.title,
    creator: 'Folio',
    author: author.isEmpty ? null : author,
  );
  pw.Widget paragraph(ProseBlock b) {
    if (b.kind == BlockKind.scene) return pw.Center(child: pw.Text(b.text));
    final heading = b.kind == BlockKind.heading;
    final quote = b.kind == BlockKind.quote;
    final marker = switch (b.kind) {
      BlockKind.bullet => '•   ',
      BlockKind.number => '${b.number}.   ',
      _ => '',
    };
    return pw.RichText(
      overflow: pw.TextOverflow.span,
      textAlign: b.kind == BlockKind.scene
          ? pw.TextAlign.center
          : pw.TextAlign.left,
      text: pw.TextSpan(
        style: pw.TextStyle(
          fontSize: heading ? (18.0 - b.depth * .6) : 13.0,
          lineSpacing: 3.5,
          fontWeight: heading ? pw.FontWeight.bold : pw.FontWeight.normal,
          fontStyle: quote ? pw.FontStyle.italic : pw.FontStyle.normal,
        ),
        children: [
          if (marker.isNotEmpty) pw.TextSpan(text: marker),
          for (final r in b.runs)
            pw.TextSpan(
              text: r.text.replaceAll('\t', '    '),
              annotation: r.url == null ? null : pw.AnnotationUrl(r.url!),
              style: pw.TextStyle(
                font: r.code ? type[4] : null,
                fontSize: r.code ? 10 : null,
                fontWeight: r.bold ? pw.FontWeight.bold : null,
                fontStyle: r.italic ? pw.FontStyle.italic : null,
                decoration: r.strike
                    ? pw.TextDecoration.lineThrough
                    : r.url != null
                    ? pw.TextDecoration.underline
                    : null,
              ),
            ),
        ],
      ),
    );
  }

  for (final chapter in book.chapters) {
    doc.addPage(
      pw.MultiPage(
        pageFormat: page,
        margin: pw.EdgeInsets.fromLTRB(margin, margin, margin, margin * .65),
        maxPages: 12000,
        footer: (ctx) => pw.Center(
          child: pw.Padding(
            padding: const pw.EdgeInsets.only(top: 14),
            child: pw.Text(
              ctx.pageNumber.toString(),
              style: const pw.TextStyle(fontSize: 10),
            ),
          ),
        ),
        build: (_) => [
          pw.Text(
            chapter.title,
            overflow: pw.TextOverflow.span,
            style: pw.TextStyle(fontSize: 23, fontWeight: pw.FontWeight.bold),
          ),
          for (final block in chapter.blocks) ...[
            pw.SizedBox(height: block.kind == BlockKind.heading ? 13 : 7),
            paragraph(block),
          ],
        ],
      ),
    );
  }
  return doc.save();
}
