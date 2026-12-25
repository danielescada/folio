part of 'publication.dart';

const _odf = 'urn:oasis:names:tc:opendocument:xmlns';
const _xmlns =
    '''xmlns:office="$_odf:office:1.0" xmlns:style="$_odf:style:1.0"
 xmlns:text="$_odf:text:1.0" xmlns:fo="$_odf:xsl-fo-compatible:1.0"
 xmlns:xlink="http://www.w3.org/1999/xlink" office:version="1.3"''';

Uint8List _odt(Publication book) {
  final mime = OutputFormat.odt.mime;
  final body = StringBuffer();
  String run(ProseRun r) {
    var value = _xml(r.text)
        .replaceAllMapped(
          RegExp(r' {2,}|^ | $'),
          (m) => '<text:s text:c="${m[0]!.length}"/>',
        )
        .replaceAll('\t', '<text:tab/>');
    if (r.style != 0)
      value = '<text:span text:style-name="T${r.style}">$value</text:span>';
    if (r.url != null)
      value =
          '<text:a xlink:type="simple" xlink:href="${_xml(r.url!)}">$value</text:a>';
    return value;
  }

  for (final (i, chapter) in book.chapters.indexed) {
    body.write(
      '<text:h text:style-name="${i > 0 ? "Chapter" : "Heading1"}" text:outline-level="1">${_xml(chapter.title)}</text:h>',
    );
    BlockKind? list;
    void closeList() {
      if (list != null) body.write('</text:list>');
      list = null;
    }

    for (final b in chapter.blocks) {
      final value = b.runs.map(run).join();
      if (list != b.kind) closeList();
      if (b.kind == BlockKind.number || b.kind == BlockKind.bullet) {
        final ordered = b.kind == BlockKind.number;
        final start = list == null && ordered
            ? ' text:start-value="${b.number}"'
            : '';
        if (list == null)
          body.write(
            '<text:list text:style-name="${ordered ? "Ordered" : "Bullets"}">',
          );
        body.write(
          '<text:list-item$start><text:p text:style-name="Body">$value</text:p></text:list-item>',
        );
        list = b.kind;
      } else if (b.kind == BlockKind.heading) {
        final n = b.depth + 1;
        body.write(
          '<text:h text:style-name="Heading$n" text:outline-level="$n">$value</text:h>',
        );
      } else {
        final style = switch (b.kind) {
          BlockKind.quote => 'Quote',
          BlockKind.scene => 'Scene',
          _ => 'Body',
        };
        body.write('<text:p text:style-name="$style">$value</text:p>');
      }
    }
    closeList();
  }
  final styles = StringBuffer();
  for (int n = 1; n <= 7; n++) {
    styles.write(
      '''<style:style style:name="Heading$n" style:display-name="Heading $n" style:family="paragraph" style:parent-style-name="Body" style:default-outline-level="$n">
   <style:paragraph-properties fo:keep-with-next="always" fo:margin-top="0.4cm"/>
   <style:text-properties fo:font-size="${n == 1
          ? 19
          : n == 2
          ? 16
          : 13}pt" fo:font-weight="bold"/></style:style>''',
    );
  }
  for (int s = 1; s < 16; s++) {
    final props = [
      if (s & 1 != 0) 'fo:font-weight="bold"',
      if (s & 2 != 0) 'fo:font-style="italic"',
      if (s & 4 != 0) 'style:text-line-through-style="solid"',
      if (s & 8 != 0) 'fo:font-family="monospace"',
    ].join(' ');
    styles.write(
      '<style:style style:name="T$s" style:family="text"><style:text-properties $props/></style:style>',
    );
  }
  return _zip({
    'META-INF/manifest.xml':
        '''<manifest:manifest xmlns:manifest="$_odf:manifest:1.0" manifest:version="1.3">
    <manifest:file-entry manifest:full-path="/" manifest:media-type="$mime" manifest:version="1.3"/>
    <manifest:file-entry manifest:full-path="content.xml" manifest:media-type="text/xml"/>
    <manifest:file-entry manifest:full-path="styles.xml" manifest:media-type="text/xml"/></manifest:manifest>''',
    'styles.xml':
        '''<office:document-styles $_xmlns><office:styles>
    <style:style style:name="Body" style:family="paragraph">
    <style:paragraph-properties fo:line-height="150%" fo:margin-bottom="0.2cm"/>
    <style:text-properties fo:font-family="Times New Roman" fo:font-size="12pt" fo:language="${book.language.split('-').first}" fo:country="${book.language.split('-').last}"/></style:style>
    $styles
    <style:style style:name="Chapter" style:family="paragraph" style:parent-style-name="Heading1"><style:paragraph-properties fo:break-before="page"/></style:style>
    <style:style style:name="Quote" style:family="paragraph" style:parent-style-name="Body"><style:paragraph-properties fo:margin-left="1cm" fo:margin-right="1cm"/></style:style>
    <style:style style:name="Scene" style:family="paragraph" style:parent-style-name="Body"><style:paragraph-properties fo:text-align="center"/></style:style>
    <text:list-style style:name="Ordered"><text:list-level-style-number text:level="1" style:num-format="1" style:num-suffix="."><style:list-level-properties text:space-before="0.5cm" text:min-label-width="0.6cm"/></text:list-level-style-number></text:list-style>
    <text:list-style style:name="Bullets"><text:list-level-style-bullet text:level="1" text:bullet-char="•"><style:list-level-properties text:space-before="0.5cm" text:min-label-width="0.6cm"/></text:list-level-style-bullet></text:list-style>
   </office:styles></office:document-styles>''',
    'content.xml':
        '<office:document-content $_xmlns><office:body><office:text>$body</office:text></office:body></office:document-content>',
  }, mime: mime);
}
