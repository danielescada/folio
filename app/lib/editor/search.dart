part of 'manuscript.dart';

typedef Passage = ({
  TextRange range,
  String excerpt,
  TextRange emphasis,
  int index,
  bool editable,
});
typedef Matches = ({
  List<Passage> hits,
  int count,
  int editable,
  String? updated,
});

/// Search rendered text even in source mode. Offsets returned to the editor
/// are always source offsets. Code and links' URL components are excluded.
Matches searchProse(
  String source,
  String query, {
  bool whole = false,
  bool exact = false,
  String? replacement,
  int? only,
  int limit = 100,
  int offset = 0,
}) {
  final hits = <Passage>[];
  var count = 0, editable = 0;
  if (query.isEmpty || query.contains('\n'))
    return (hits: hits, count: 0, editable: 0, updated: null);
  final doc = _Markdown(source);
  final escaped = RegExp.escape(query);
  final pattern = RegExp(
    whole
        ? r'(?<![\p{L}\p{N}\p{M}_])' + escaped + r'(?![\p{L}\p{N}\p{M}_])'
        : escaped,
    caseSensitive: exact,
    unicode: true,
  );
  final out = StringBuffer();
  var cursor = 0;
  for (final line in doc.lines) {
    if (line.literal || line.delimiter) continue;
    final text = doc.visible.substring(line.start, line.end);
    final fragments = <_Fragment>[];
    var at = line.start;
    for (final m in pattern.allMatches(text)) {
      if (line.bullet != null && m.start < 2) continue;
      final a = line.start + m.start, b = line.start + m.end;
      final pieces = line.slice(a, b).toList();
      if (pieces.any((f) => f.$2.any((tag) => tag.$1 == '`'))) continue;
      final styles = doc.styles(a, b);
      // A match spanning a link boundary is navigable. It cannot safely
      // inherit a single destination, so exclude it from bulk edits.
      final canEdit = !pieces.any(
        (f) => f.$2.any((tag) => tag.$1 == '[' && !styles.contains(tag)),
      );
      if (count >= offset && hits.length < limit) {
        final from = m.start < 34 ? 0 : m.start - 26;
        final start = from > 0 && text.codeUnitAt(from) & 0xfc00 == 0xdc00
            ? from - 1
            : from;
        final to = text.length - m.end < 44 ? text.length : m.end + 34;
        final end = to < text.length && text.codeUnitAt(to) & 0xfc00 == 0xdc00
            ? to + 1
            : to;
        hits.add((
          range: TextRange(
            start: line.sourceOffset(a),
            end: line.sourceOffset(b, trailing: true),
          ),
          excerpt:
              (start > 0 ? '…' : '') +
              text.substring(start, end) +
              (end < text.length ? '…' : ''),
          index: count,
          emphasis: TextRange(
            start: m.start - start + (start > 0 ? 1 : 0),
            end: m.end - start + (start > 0 ? 1 : 0),
          ),
          editable: canEdit,
        ));
      }
      if (canEdit) editable++;
      if (replacement != null && canEdit && (only == null || only == count)) {
        fragments.addAll(line.slice(at, a));
        if (replacement.isNotEmpty) fragments.add((replacement, styles));
        at = b;
      }
      count++;
    }
    if (at == line.start) continue;
    fragments.addAll(line.slice(at, line.end));
    final encoded = line.prefix + _encode(fragments, line.bullet);
    out.write(source.substring(cursor, line.sourceStart));
    out.write(encoded);
    cursor = line.sourceEnd;
  }
  if (cursor != 0) out.write(source.substring(cursor));
  return (
    hits: hits,
    count: count,
    editable: editable,
    updated: cursor == 0 ? null : out.toString(),
  );
}
