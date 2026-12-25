part of 'publication.dart';

const _xhtml = 'http://www.w3.org/1999/xhtml';
String _htmlRun(ProseRun run) {
  var value = _xml(run.text);
  if (run.code) value = '<code>$value</code>';
  if (run.bold) value = '<strong>$value</strong>';
  if (run.italic) value = '<em>$value</em>';
  if (run.strike) value = '<s>$value</s>';
  if (run.url != null) value = '<a href="${_xml(run.url!)}">$value</a>';
  return value;
}

String _chapterBody(Chapter chapter) {
  final body = StringBuffer('<h1>${_xml(chapter.title)}</h1>');
  String list = '';
  void closeList() {
    if (list.isNotEmpty) body.write('</$list>');
    list = '';
  }

  for (final b in chapter.blocks) {
    final content = b.runs.map(_htmlRun).join();
    final kind = switch (b.kind) {
      BlockKind.number => 'ol',
      BlockKind.bullet => 'ul',
      _ => '',
    };
    if (list != kind) closeList();
    if (kind.isNotEmpty) {
      if (list.isEmpty)
        body.write(kind == 'ol' ? '<ol start="${b.number}">' : '<ul>');
      body.write('<li>$content</li>');
      list = kind;
      continue;
    }
    final header = 'h${(b.depth + 1).clamp(2, 6)}';
    body.write(switch (b.kind) {
      BlockKind.scene => '<hr/>',
      BlockKind.code => '<pre>$content</pre>',
      BlockKind.heading => '<$header>$content</$header>',
      BlockKind.quote => '<blockquote><p>$content</p></blockquote>',
      _ => '<p>$content</p>',
    });
  }
  closeList();
  return body.toString();
}

Uint8List _epub(Publication book, String author) {
  final title = _xml(book.title), lang = book.language;
  final modified =
      DateTime.now().toUtc().toIso8601String().split('.').first + 'Z';
  final content = <String, String>{};
  final links = StringBuffer(), items = StringBuffer(), spine = StringBuffer();
  String page(String name, String body) =>
      '''<html xmlns="$_xhtml" xmlns:epub="http://www.idpf.org/2007/ops" xml:lang="$lang" lang="$lang">
 <head><title>$name</title><style>body{margin:5%;line-height:1.45}p{margin:0;text-indent:1.25em}blockquote p,h1+p,h2+p,hr+p{text-indent:0}hr{width:20%;margin:1.5em auto}pre{white-space:pre-wrap}h1,h2,h3{break-after:avoid}</style></head><body>$body</body></html>''';
  for (final (i, chapter) in book.chapters.indexed) {
    final name = _xml(chapter.title), path = 'chapter-${i + 1}.xhtml';
    content['EPUB/$path'] = page(name, _chapterBody(chapter));
    items.write(
      '<item id="c$i" href="$path" media-type="application/xhtml+xml"/>',
    );
    spine.write('<itemref idref="c$i"/>');
    links.write('<li><a href="$path">$name</a></li>');
  }
  final toc = lang == 'pt-BR' ? 'Sumário' : 'Contents';
  final identifier = sha256
      .convert(
        utf8.encode(jsonEncode([title, author, lang, ...content.values])),
      )
      .toString();
  return _zip({
    'META-INF/container.xml':
        '''<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container"><rootfiles>
 <rootfile full-path="EPUB/package.opf" media-type="application/oebps-package+xml"/></rootfiles></container>''',
    'EPUB/package.opf':
        '''<package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="book">
 <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
 <dc:identifier id="book">urn:sha256:$identifier</dc:identifier>
 <dc:title>$title</dc:title><dc:language>$lang</dc:language>
 ${author.isEmpty ? '' : '<dc:creator>${_xml(author)}</dc:creator>'}
 <meta property="dcterms:modified">$modified</meta></metadata>
 <manifest><item id="nav" href="nav.xhtml" media-type="application/xhtml+xml" properties="nav"/>$items</manifest>
 <spine>$spine</spine></package>''',
    'EPUB/nav.xhtml': page(
      toc,
      '<nav epub:type="toc"><h1>$toc</h1><ol>$links</ol></nav>',
    ),
    ...content,
  }, mime: OutputFormat.epub.mime);
}
