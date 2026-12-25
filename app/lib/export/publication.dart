import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import '../editor/manuscript.dart';

part 'docx.dart';
part 'odt.dart';

enum OutputFormat {
  md('Markdown', 'text/markdown'),
  docx(
    'DOCX',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  ),
  odt('ODT', 'application/vnd.oasis.opendocument.text');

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
  List<ChapterSource> input,
) => Isolate.run(() {
  final book = Publication(title, language, input);
  return switch (format) {
    OutputFormat.md => throw ArgumentError('Use unchanged Markdown source'),
    OutputFormat.docx => _docx(book),
    OutputFormat.odt => _odt(book),
  };
});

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
