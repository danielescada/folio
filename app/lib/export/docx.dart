part of 'publication.dart';

const _word = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main';
const _rels =
    'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
const _package = 'http://schemas.openxmlformats.org/package/2006/relationships';
const _wordType =
    'application/vnd.openxmlformats-officedocument.wordprocessingml';

Uint8List _docx(Publication book) {
  final links = <String, int>{};
  final content = StringBuffer(), numbers = StringBuffer();
  int list = 0;
  String run(ProseRun r) {
    final properties = [
      if (r.code) '<w:rFonts w:ascii="Courier New" w:hAnsi="Courier New"/>',
      if (r.bold) '<w:b/>',
      if (r.italic) '<w:i/>',
      if (r.strike) '<w:strike/>',
      if (r.url != null) '<w:u w:val="single"/>',
    ].join();
    final value = _xml(
      r.text,
    ).replaceAll('\t', '</w:t><w:tab/><w:t xml:space="preserve">');
    final span =
        '<w:r><w:rPr>$properties</w:rPr><w:t xml:space="preserve">$value</w:t></w:r>';
    if (r.url == null) return span;
    final key = links.putIfAbsent(r.url!, () => links.length + 1);
    return '<w:hyperlink r:id="link$key">$span</w:hyperlink>';
  }

  for (final (i, chapter) in book.chapters.indexed) {
    content.write(
      '<w:p><w:pPr><w:pStyle w:val="Heading1"/>${i > 0 ? '<w:pageBreakBefore/>' : ''}</w:pPr>${run(ProseRun(chapter.title))}</w:p>',
    );
    BlockKind? previous;
    for (final b in chapter.blocks) {
      final style = switch (b.kind) {
        BlockKind.heading => 'Heading${b.depth + 1}',
        BlockKind.quote => 'Quote',
        BlockKind.scene => 'Scene',
        BlockKind.code => 'Code',
        _ => 'Normal',
      };
      final isList = b.kind == BlockKind.bullet || b.kind == BlockKind.number;
      if (isList && previous != b.kind) {
        list++;
        final ordered = b.kind == BlockKind.number;
        numbers.write(
          '<w:num w:numId="$list"><w:abstractNumId w:val="${ordered ? 1 : 0}"/><w:lvlOverride w:ilvl="0"><w:startOverride w:val="${ordered ? b.number : 1}"/></w:lvlOverride></w:num>',
        );
      }
      content.write('<w:p><w:pPr><w:pStyle w:val="$style"/>');
      if (isList)
        content.write(
          '<w:numPr><w:ilvl w:val="0"/><w:numId w:val="$list"/></w:numPr>',
        );
      content.write('</w:pPr>${b.runs.map(run).join()}</w:p>');
      previous = b.kind;
    }
  }
  final headings = [
    for (int level = 1; level <= 7; level++)
      '''
 <w:style w:type="paragraph" w:styleId="Heading$level">
 <w:name w:val="heading $level"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/>
 <w:pPr><w:keepNext/><w:spacing w:before="220" w:after="160"/><w:outlineLvl w:val="${level - 1}"/></w:pPr>
 <w:rPr><w:b/><w:sz w:val="${level == 1
          ? 38
          : level == 2
          ? 32
          : 26}"/></w:rPr></w:style>''',
  ].join();
  String listStyle(int id, String type, String marker) =>
      '''
 <w:abstractNum w:abstractNumId="$id"><w:multiLevelType w:val="singleLevel"/>
 <w:lvl w:ilvl="0"><w:start w:val="1"/><w:numFmt w:val="$type"/><w:lvlText w:val="$marker"/>
 <w:pPr><w:ind w:left="720" w:hanging="360"/></w:pPr></w:lvl></w:abstractNum>''';
  return _zip({
    '[Content_Types].xml':
        '''<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/word/document.xml" ContentType="$_wordType.document.main+xml"/>
  <Override PartName="/word/styles.xml" ContentType="$_wordType.styles+xml"/>
  <Override PartName="/word/numbering.xml" ContentType="$_wordType.numbering+xml"/></Types>''',
    '_rels/.rels':
        '<Relationships xmlns="$_package"><Relationship Id="doc" Type="$_rels/officeDocument" Target="word/document.xml"/></Relationships>',
    'word/_rels/document.xml.rels':
        '''<Relationships xmlns="$_package">
  <Relationship Id="styles" Type="$_rels/styles" Target="styles.xml"/>
  <Relationship Id="numbers" Type="$_rels/numbering" Target="numbering.xml"/>
  ${links.entries.map((e) => '<Relationship Id="link${e.value}" Type="$_rels/hyperlink" Target="${_xml(e.key)}" TargetMode="External"/>').join()}</Relationships>''',
    'word/document.xml':
        '''<w:document xmlns:w="$_word" xmlns:r="$_rels"><w:body>$content
  <w:sectPr><w:pgSz w:w="11906" w:h="16838"/><w:pgMar w:top="1440" w:right="1440" w:bottom="1440" w:left="1440" w:header="720" w:footer="720" w:gutter="0"/></w:sectPr></w:body></w:document>''',
    'word/numbering.xml':
        '<w:numbering xmlns:w="$_word">${listStyle(0, "bullet", "•")}${listStyle(1, "decimal", "%1.")}$numbers</w:numbering>',
    'word/styles.xml':
        '''<w:styles xmlns:w="$_word">
  <w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/>
  <w:pPr><w:spacing w:after="120" w:line="360" w:lineRule="auto"/></w:pPr>
  <w:rPr><w:rFonts w:ascii="Times New Roman" w:hAnsi="Times New Roman"/><w:sz w:val="24"/><w:lang w:val="${book.language}"/></w:rPr></w:style>
  $headings
  <w:style w:type="paragraph" w:styleId="Quote"><w:name w:val="Quote"/><w:basedOn w:val="Normal"/><w:pPr><w:ind w:left="600" w:right="480"/></w:pPr></w:style>
  <w:style w:type="paragraph" w:styleId="Code"><w:name w:val="Code"/><w:basedOn w:val="Normal"/></w:style>
  <w:style w:type="paragraph" w:styleId="Scene"><w:name w:val="Scene break"/><w:basedOn w:val="Normal"/><w:pPr><w:jc w:val="center"/></w:pPr></w:style>
  </w:styles>''',
  });
}
