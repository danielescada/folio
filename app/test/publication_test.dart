import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writer/export/publication.dart';
import 'package:writer/editor/manuscript.dart';
import 'package:xml/xml.dart';

const sample = [
  (
    title: 'Prólogo & <céu>',
    text:
        '## O rio\nA **lua** & *maré* “azul”.  [Link](https://example.org/?a=b&c=d)\n\n> Um dia.\n- Uma\n- Duas\n---\n1. One\n2. Two\n\n`code`',
  ),
  (title: 'The end', text: 'Nas **ondas**. Ação!'),
  (title: 'Vazio', text: ''),
];
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'EPUB 3 exposes language, optional author, navigation and chapter spine',
    () async {
      final bytes = await generateBook(
        OutputFormat.epub,
        'Mar & Sol',
        'pt-BR',
        sample,
        author: 'Ana <B>',
      );
      final zip = ZipDecoder().decodeBytes(bytes, verify: true);
      expect(zip.files.first.name, 'mimetype');
      expect(zip.files.first.compression, CompressionType.none);
      for (final part in zip.files.skip(1))
        XmlDocument.parse(utf8.decode(part.content));
      final metadata = utf8.decode(zip.findFile('EPUB/package.opf')!.content);
      expect(metadata, contains('pt-BR'));
      expect(metadata, contains('Ana &lt;B&gt;'));
      expect(metadata, contains('idref="c2"'));
      final toc = utf8.decode(zip.findFile('EPUB/nav.xhtml')!.content);
      expect(toc, contains('Sumário'));
      const path = String.fromEnvironment('FOLIO_EXPORT_CHECK');
      if (path.isNotEmpty) await File('$path/folio.epub').writeAsBytes(bytes);
    },
  );
  test('PDF embeds fonts and flows a long passage across pages', () async {
    final bytes = await generateBook(
      OutputFormat.pdf,
      'Test & ação',
      'pt-BR',
      [
        ...sample,
        (
          title: 'Chapter Four',
          text:
              ('Uma **palavra** no início. ' +
              ('trecho com pontuação. ' * 530) +
              'Até amanhã.'),
        ),
      ],
      pageSize: '14 × 21 cm',
      author: 'Test Writer',
    );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(String.fromCharCodes(bytes), contains('/FontFile2'));
    const path = String.fromEnvironment('FOLIO_EXPORT_CHECK');
    if (path.isNotEmpty) await File('$path/folio.pdf').writeAsBytes(bytes);
  });
  test(
    'The publishing model preserves semantic styles but drops active URLs',
    () {
      final list = exportBlocks(
        '**Bold** and *soft* [X](javascript:bad)\n> Fala\n~~~\n# code\n~~~\n---',
      );
      expect(list.first.runs.first.bold, true);
      expect(list.first.runs.any((r) => r.italic), true);
      expect(list.first.runs.last.url, isNull);
      expect(list[1].kind, BlockKind.quote);
      expect(list[2].text, '# code');
      expect(list[3].kind, BlockKind.scene);
    },
  );
  for (final format in [OutputFormat.docx, OutputFormat.odt]) {
    test(
      'Offline ${format.label} package parses and contains an ordered manuscript',
      () async {
        final bytes = await generateBook(format, 'Mar', 'pt-BR', sample);
        final zip = ZipDecoder().decodeBytes(bytes, verify: true);
        final xml = <String, String>{};
        for (final part in zip.files) {
          if (part.name == 'mimetype') continue;
          final value = utf8.decode(part.content);
          XmlDocument.parse(value);
          xml[part.name] = value;
        }
        final odt = format == OutputFormat.odt;
        if (odt) {
          expect(utf8.decode(zip.files.first.content), format.mime);
          expect(zip.files.first.compression, CompressionType.none);
        }
        final main = xml[odt ? 'content.xml' : 'word/document.xml']!;
        expect(main, contains('Ação'));
        expect(main, contains('Prólogo &amp; &lt;céu&gt;'));
        expect(main.indexOf('Prólogo'), lessThan(main.indexOf('The end')));
        expect(main, contains(odt ? 'Chapter' : 'pageBreakBefore'));
        expect(main, contains(odt ? 'text:list-item' : 'w:numPr'));
        expect(main, isNot(contains('**lua')));
        expect(xml.values.join(), contains('https://example.org/?a=b&amp;c=d'));
        const path = String.fromEnvironment('FOLIO_EXPORT_CHECK');
        if (path.isNotEmpty)
          await File('$path/folio.${format.name}').writeAsBytes(bytes);
      },
    );
  }
}
