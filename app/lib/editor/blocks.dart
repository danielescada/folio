part of 'manuscript.dart';

enum BlockKind { prose, heading, quote, bullet, number, scene, code }

class ProseRun {
  const ProseRun(
    this.text, {
    this.bold = false,
    this.italic = false,
    this.strike = false,
    this.code = false,
    this.url,
  });
  final String text;
  final String? url;
  final bool bold, italic, strike, code;
  int get style =>
      (bold ? 1 : 0) | (italic ? 2 : 0) | (strike ? 4 : 0) | (code ? 8 : 0);
}

class ProseBlock {
  const ProseBlock(
    this.runs, {
    this.kind = BlockKind.prose,
    this.depth = 0,
    this.number = 0,
  });
  final List<ProseRun> runs;
  final BlockKind kind;
  final int depth, number;
  String get text => runs.map((r) => r.text).join();
}

String? _webLink(List<_Tag> tags) {
  final link = tags.where((t) => t.$1 == '[').firstOrNull?.$2;
  if (link == null) return null;
  final uri = Uri.tryParse(link.substring(2, link.length - 1));
  if (uri == null ||
      !(uri.scheme == 'mailto' ||
          (['http', 'https'].contains(uri.scheme) && uri.host.isNotEmpty)))
    return null;
  return uri.toString();
}

// Reuse the view parser. No Flutter spans, highlights or cursor metadata
// cross into the exported manuscript.
List<ProseBlock> exportBlocks(String text) {
  final ordered = RegExp(r'^(\d{1,8})[.)]\s+');
  final scene = RegExp(r'^ {0,3}(?:\*\s*\*\s*\*+|-{3,}|_{3,})\s*$');
  final blocks = <ProseBlock>[];
  for (final line in _Markdown(text).lines) {
    if (line.delimiter) continue;
    if (line.literal) {
      blocks.add(
        ProseBlock([ProseRun(line.raw, code: true)], kind: BlockKind.code),
      );
      continue;
    }
    if (scene.hasMatch(line.raw)) {
      blocks.add(const ProseBlock([ProseRun('* * *')], kind: BlockKind.scene));
      continue;
    }
    final num = ordered.firstMatch(line.raw);
    final kind = line.bullet != null
        ? BlockKind.bullet
        : num != null
        ? BlockKind.number
        : line.prefix.startsWith('#')
        ? BlockKind.heading
        : line.prefix.startsWith('>')
        ? BlockKind.quote
        : BlockKind.prose;
    final runs = <ProseRun>[];
    for (final run in line.runs) {
      if (line.bullet != null && run.start == 0) continue;
      final styles = run.tags.map(_kind).toSet();
      final skip = math.max(0, (num?.end ?? 0) - run.start);
      if (skip >= run.text.length) continue;
      runs.add(
        ProseRun(
          run.text.substring(skip),
          bold: styles.contains('**'),
          italic: styles.contains('*'),
          strike: styles.contains('~~'),
          code: styles.contains('\x60'),
          url: _webLink(run.tags),
        ),
      );
    }
    if (runs.isEmpty && kind == BlockKind.prose) continue;
    blocks.add(
      ProseBlock(
        runs,
        kind: kind,
        depth: kind == BlockKind.heading ? line.prefix.trim().length : 0,
        number: num == null ? 0 : int.parse(num[1]!),
      ),
    );
  }
  return blocks;
}
