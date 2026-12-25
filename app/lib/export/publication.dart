import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart' show sha256;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:flutter/services.dart' show rootBundle;
import '../editor/manuscript.dart';

part 'docx.dart';
part 'odt.dart';
part 'epub.dart';
part 'pdf.dart';

enum OutputFormat {
  md('Markdown', 'text/markdown'),
  docx(
    'DOCX',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  ),
  odt('ODT', 'application/vnd.oasis.opendocument.text'),
  epub('EPUB', 'application/epub+zip'),
  pdf('PDF', 'application/pdf');

  const OutputFormat(this.label, this.mime);
  final String label, mime;
}

typedef ChapterSource = ({String title, String text});
typedef Chapter = ({String title, List<ProseBlock> blocks});

class Publication {
  Publication(this.title, this.language, List<ChapterSource> input)
    : chapters = [
        for (final c in input) (title: c.title, blocks: exportBlocks(c.text)),
      ];
  final String title, language;
  final List<Chapter> chapters;
}

Future<Uint8List> generateBook(
  OutputFormat format,
  String title,
  String language,
  List<ChapterSource> input, {
  String author = '',
  String pageSize = 'A4',
}) async {
  final faces = format == OutputFormat.pdf ? await _loadFaces() : <ByteData>[];
  return Isolate.run(() async {
    final book = Publication(title, language, input);
    return switch (format) {
      OutputFormat.md => throw ArgumentError('Use unchanged Markdown source'),
      OutputFormat.docx => _docx(book),
      OutputFormat.odt => _odt(book),
      OutputFormat.epub => _epub(book, author),
      OutputFormat.pdf => await _pdf(book, author, pageSize, faces),
    };
  });
}

const _xmlHeader = '<?xml version="1.0" encoding="UTF-8"?>';
final _forbidden = RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f\ufffe\uffff]');
String _xml(String value) => const HtmlEscape()
    .convert(value.replaceAll(_forbidden, ''))
    .replaceAll('&#47;', '/');

Uint8List _zip(Map<String, String> parts, {String? mime}) {
  final archive = Archive();
  if (mime != null)
    archive.addFile(
      ArchiveFile.string('mimetype', mime)..compression = CompressionType.none,
    );
  for (final part in parts.entries)
    archive.addFile(ArchiveFile.string(part.key, _xmlHeader + part.value));
  return ZipEncoder().encodeBytes(archive);
}
