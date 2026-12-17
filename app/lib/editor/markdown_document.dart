part of 'manuscript.dart';

// A run contains only text the user can select. Delimiters, including link
// destinations, live in the Markdown source, outside the platform text field.
typedef _Tag = (String, String);
typedef _Fragment = (String, List<_Tag>);
typedef _Run = ({
  int raw,
  int start,
  String text,
  List<_Tag> tags,
  bool escaped,
});

String _kind(_Tag tag) => switch (tag.$1) {
  '_' => '*',
  '__' => '**',
  _ => tag.$1,
};

class _Line {
  _Line(this.raw, this.sourceStart, this.start, String? fence) : runs = [] {
    final code = _fence.firstMatch(raw);
    if (fence != null || code != null) {
      if (fence == null ||
          (code != null &&
              code[1]!.startsWith(fence) &&
              code[2]!.trim().isEmpty)) {
        prefix = raw;
        nextFence = fence == null ? code![1] : null;
        delimiter = true;
      } else {
        nextFence = fence;
        literal = true;
        _add(0, raw, const []);
      }
      return;
    }
    final m = _block.firstMatch(raw);
    if (m != null) {
      if (m[1]!.startsWith('#') || m[1] == '>') {
        prefix = m[0]!;
      } else {
        bullet = raw[0];
        _add(0, '•' + raw.substring(1, m.end), const []);
      }
    }
    _inline(m?.end ?? 0, raw.length, const []);
  }

  // Runs use line-relative offsets and are immutable once parsing finishes.
  _Line.shifted(_Line line, this.sourceStart, this.start)
    : raw = line.raw,
      runs = line.runs,
      length = line.length,
      prefix = line.prefix,
      nextFence = line.nextFence,
      bullet = line.bullet,
      literal = line.literal,
      delimiter = line.delimiter;

  static final _fence = RegExp(r'^ {0,3}(\x60{3,}|~{3,})(.*)$');
  static final _block = RegExp(r'^(#{1,6}|>|[-+*])[ \t]');
  static final _tokens = RegExp(
    r'(?<!\\)(?:\\[*_~\x60\[\]#>+-]|\x60[^\x60\n]+\x60|\[[^\]\n]+\]\((?:[^()\n]|\([^()\n]*\))*\)|\*+|_+|~~)',
  );
  static final _word = RegExp(r'[\p{L}\p{N}]', unicode: true);

  final String raw;
  final int sourceStart, start;
  final List<_Run> runs;
  int length = 0;
  String prefix = '';
  String? nextFence, bullet;
  bool literal = false, delimiter = false;
  int get end => start + length;
  int get sourceEnd => sourceStart + raw.length;

  void _add(
    int rawOffset,
    String content,
    List<_Tag> tags, {
    bool escaped = false,
  }) {
    if (content.isEmpty) return;
    runs.add((
      raw: rawOffset,
      start: length,
      text: content,
      tags: tags,
      escaped: escaped,
    ));
    length += content.length;
  }

  // Pair inline markers before emitting runs. Unpaired punctuation stays
  // literal. A closing *** can end two different spans, as in **a *b***.
  void _inline(int from, int to, List<_Tag> outer) {
    if (from >= to) return;
    final source = raw.substring(from, to);
    if (!_tokens.hasMatch(source)) {
      _add(from, source, outer);
      return;
    }
    final events = <int, (_Tag, bool)>{};
    final stack = <(int, String)>[];
    for (final m in _tokens.allMatches(raw, from)) {
      if (m.end > to) break;
      final token = m[0]!;
      final symbol = token[0];
      if (symbol == '\\') {
        events[m.start] = ((symbol, ''), true);
        continue;
      }
      if (symbol == '[' || symbol == '`') {
        final right = symbol == '['
            ? token.substring(token.indexOf(']('))
            : symbol;
        final tag = (symbol, right);
        events[m.start] = (tag, true);
        events[m.end - right.length] = (tag, false);
        continue;
      }
      final before = m.start == from ? '' : raw[m.start - 1];
      final after = m.end == to ? '' : raw[m.end];
      var count = token.length;
      var cursor = m.start;
      final opens =
          after.trim().isNotEmpty && (symbol != '_' || !_word.hasMatch(before));
      final closes =
          before.trim().isNotEmpty && (symbol != '_' || !_word.hasMatch(after));
      if (closes) {
        while (stack.isNotEmpty && count > 0) {
          final (left, pending) = stack.last;
          if (pending[0] != symbol) break;
          if (pending.length == 2 && count == 1) break;
          if (pending.length == 1 && token.length == 2 && opens) break;
          final n = pending.length >= 2 && count >= 2 ? 2 : 1;
          final marker = symbol * n;
          final tag = (marker, marker);
          final offset = left + pending.length - n;
          events[offset] = (tag, true);
          events[cursor] = (tag, false);
          stack.removeLast();
          if (pending.length > n) stack.add((left, pending.substring(n)));
          cursor += n;
          count -= n;
        }
      }
      if (opens && count > 0 && count <= 3) {
        stack.add((cursor, symbol * count));
      }
    }
    var pos = from;
    var active = outer;
    for (final at in events.keys.toList()..sort()) {
      final (tag, opening) = events[at]!;
      if (tag.$1 == '\\') {
        _add(pos, raw.substring(pos, at), active);
        _add(at + 1, raw[at + 1], active, escaped: true);
        pos = at + 2;
        continue;
      }
      if (!opening && tag.$1 == '[') {
        _inline(pos, at, active);
      } else {
        _add(pos, raw.substring(pos, at), active);
      }
      if (opening) {
        active = [...active, tag];
        pos = at + tag.$1.length;
      } else {
        active = active.sublist(0, active.length - 1);
        pos = at + tag.$2.length;
      }
    }
    _add(pos, raw.substring(pos, to), active);
  }

  // The left and right sides of a visible boundary can be separated by
  // multiple Markdown tokens. Select the content side at each end of a range.
  int sourceOffset(int pos, {bool trailing = false}) {
    final local = pos - start;
    for (final r in runs) {
      final n = local - r.start;
      if (n < r.text.length || (trailing && n == r.text.length)) {
        return sourceStart + r.raw + n;
      }
    }
    return sourceEnd;
  }

  int visibleOffset(int pos) {
    final local = pos - sourceStart;
    for (final r in runs) {
      if (local <= r.raw) return start + r.start;
      if (local < r.raw + r.text.length) return start + r.start + local - r.raw;
    }
    return end;
  }

  Iterable<_Fragment> slice(int a, int b) sync* {
    for (final r in runs) {
      final x = start + r.start;
      if (x >= b) return;
      if (x + r.text.length <= a) continue;
      yield (
        r.escaped
            ? '\\' + r.text
            : r.text.substring(
                math.max(0, a - x),
                math.min(b - x, r.text.length),
              ),
        r.tags,
      );
    }
  }

  List<_Tag> tagsAt(int index) {
    for (final r in runs) {
      if (index < start + r.start + r.text.length) return r.tags;
    }
    return const [];
  }
}

class _Markdown {
  _Markdown(this.source, [_Markdown? previous]) {
    final buffer = StringBuffer();
    String? fence;
    var offset = 0;
    final parts = source.split('\n');
    final old = previous?.lines ?? const <_Line>[];
    final shift = old.length - parts.length;
    bool reusable(int i, String raw) =>
        i >= 0 &&
        i < old.length &&
        old[i].raw == raw &&
        (i == 0 ? null : old[i - 1].nextFence) == fence;
    for (final (i, raw) in parts.indexed) {
      if (offset != 0) buffer.write('\n');
      // A newline may shift the entire suffix. Never reuse parsed emphasis
      // if a fence was opened or closed above this line.
      final prior = reusable(i, raw)
          ? old[i]
          : shift != 0 && reusable(i + shift, raw)
          ? old[i + shift]
          : null;
      final line = prior == null
          ? _Line(raw, offset, buffer.length, fence)
          : prior.sourceStart == offset && prior.start == buffer.length
          ? prior
          : _Line.shifted(prior, offset, buffer.length);
      lines.add(line);
      for (final r in line.runs) {
        buffer.write(r.text);
      }
      offset += raw.length + 1;
      fence = line.nextFence;
    }
    visible = buffer.toString();
  }

  final String source;
  late final String visible;
  final lines = <_Line>[];

  int index(int offset, {bool raw = false}) {
    var lo = 0, hi = lines.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) ~/ 2;
      if ((raw ? lines[mid].sourceStart : lines[mid].start) <= offset) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo;
  }

  int project(int offset) => offset < 0
      ? offset
      : lines[index(offset, raw: true)].visibleOffset(offset);

  int unproject(int offset, {bool trailing = false}) => offset < 0
      ? offset
      : lines[index(offset)].sourceOffset(offset, trailing: trailing);

  TextSelection mapSelection(TextSelection s, {required bool toSource}) {
    if (!s.isValid) return s;
    int map(int offset) => toSource
        ? unproject(offset, trailing: !s.isCollapsed && offset == s.end)
        : project(offset);
    return s.copyWith(
      baseOffset: map(s.baseOffset),
      extentOffset: map(s.extentOffset),
    );
  }

  // At the edge of a run the default is plain text. Inside a run, inherit
  // styles shared by both neighbors. An explicit toggle overrides the default.
  List<_Tag> styles(int a, int b) {
    final line = lines[index(a)];
    if (line.literal || line.delimiter) return const [];
    if (a != b) {
      List<_Tag>? common;
      for (var i = index(a); i <= index(b); i++) {
        for (final (text, tags) in lines[i].slice(a, b)) {
          if (text.trim().isEmpty) continue;
          common = common == null
              ? tags
              : common
                    .where(
                      (t) =>
                          tags.contains(t) ||
                          (t.$1 != '[' &&
                              tags.any((other) => _kind(t) == _kind(other))),
                    )
                    .toList();
          if (common.isEmpty) return const [];
        }
      }
      return common ?? const [];
    }
    if (a == line.start || a == line.end) return const [];
    final left = line.tagsAt(a - 1);
    final right = line.tagsAt(a);
    return left.where(right.contains).toList();
  }

  // Rebuild just the edited lines. Keep untouched paragraphs byte for byte.
  String replace(int a, int b, String insert, List<_Tag> tags) {
    final first = lines[index(a)], last = lines[index(b)];
    if (a == 0 && b == visible.length && a != b && insert.isEmpty) return '';
    if (first == last && first.delimiter) {
      // The fence itself is never a typing target, even on a blank line.
      final at = first.nextFence == null ? first.sourceEnd : first.sourceStart;
      final patch = first.nextFence == null ? '\n' + insert : insert + '\n';
      return source.replaceRange(at, at, patch);
    }
    if (first == last && !insert.contains('\n')) {
      if (a == b &&
          tags.isEmpty &&
          a == first.end &&
          !first.raw.endsWith('_')) {
        return source.replaceRange(first.sourceEnd, first.sourceEnd, insert);
      }
      // Ordinary typing inside a run must leave all surrounding source intact,
      // including adjacent links, underscores, and deliberately spaced spans.
      for (final run in first.runs) {
        if (run.escaped) continue;
        final start = first.start + run.start, end = start + run.text.length;
        if (start > a || b > end) continue;
        if (first.bullet != null && start == first.start) continue;
        if (run.tags.length != tags.length || !tags.every(run.tags.contains))
          continue;
        if (start == a || end == b) {
          if (tags.isNotEmpty || first.raw.contains('_')) continue;
        }
        final shift = first.sourceStart + run.raw - start;
        return source.replaceRange(a + shift, b + shift, insert);
      }
    }
    final content = insert.split('\n');
    final output = StringBuffer();
    for (var i = 0; i < content.length; i++) {
      if (i > 0) output.write('\n');
      final pieces = <_Fragment>[
        if (i == 0) ...first.slice(first.start, a),
        if (content[i].isNotEmpty) (content[i], tags),
        if (i == content.length - 1) ...last.slice(b, last.end),
      ];
      final keepLast = a == first.start && b == last.start && a != b;
      final line = keepLast ? last : first;
      if (i == 0) output.write(line.prefix);
      output.write(
        _encode(
          pieces,
          line.bullet,
          protect:
              !_literalMarker.hasMatch(insert) &&
              pieces.any((p) => p.$2.isNotEmpty),
        ),
      );
    }
    return source.replaceRange(
      first.sourceStart,
      last.sourceEnd,
      output.toString(),
    );
  }

  String format(int a, int b, String kind, {String? url}) {
    final active = styles(a, b).any((t) => _kind(t) == kind);
    final first = index(a), last = index(b);
    final result = <String>[];
    for (var i = first; i <= last; i++) {
      final line = lines[i];
      final from = math.max(a, line.start), to = math.min(b, line.end);
      if (line.literal || from >= to) {
        result.add(line.raw);
        continue;
      }
      final pieces = <_Fragment>[
        ...line.slice(line.start, from),
        for (final (text, tags) in line.slice(from, to))
          (text, _withStyle(tags, kind, !active, url: url)),
        ...line.slice(to, line.end),
      ];
      result.add(line.prefix + _encode(pieces, line.bullet));
    }
    return source.replaceRange(
      lines[first].sourceStart,
      lines[last].sourceEnd,
      result.join('\n'),
    );
  }
}

List<_Tag> _withStyle(
  List<_Tag> tags,
  String kind,
  bool enable, {
  String? url,
}) {
  if (tags.any((t) => t.$1 == '`')) return tags;
  if (!enable) return tags.where((t) => _kind(t) != kind).toList();
  if (tags.any((t) => _kind(t) == kind)) return tags;
  if (kind == '[') return [('[', '](' + (url ?? 'https://') + ')'), ...tags];
  return [...tags, (kind, kind)];
}

// Close a style only when the next fragment stops using it. Keep whitespace
// outside emphasis delimiters at either end of a formatted passage.
String _encode(
  List<_Fragment> fragments,
  String? bullet, {
  bool protect = true,
}) {
  final raw = _writeFragments(fragments, bullet, protect);
  // A partial selection can split __word__ into w__or__d. Underscores
  // cannot delimit emphasis inside a word. Only change markup in that case.
  if (!raw.contains('_') ||
      !fragments.any((piece) => piece.$2.any((tag) => tag.$1.startsWith('_'))))
    return raw;
  final candidate = _Line(raw, 0, 0, null);
  final expected = fragments
      .map((f) => f.$1)
      .join()
      .replaceAllMapped(_escapedPunctuation, (m) => m[1]!);
  if (candidate.runs.map((r) => r.text).join() == expected) return raw;
  return _writeFragments(
    [
      for (final (text, tags) in fragments)
        (
          text,
          [
            for (final t in tags)
              if (t.$1.startsWith('_')) (_kind(t), _kind(t)) else t,
          ],
        ),
    ],
    bullet,
    protect,
  );
}

final _escapedPunctuation = RegExp(r'\\([*_~\x60\[\]#>+-])');
final _literalMarker = RegExp(r'(?<!\\)[*_~]');

String _writeFragments(
  List<_Fragment> fragments,
  String? bullet,
  bool protect,
) {
  final out = StringBuffer();
  List<_Tag> current = const [];
  void transition(List<_Tag> next) {
    var common = 0;
    while (common < current.length &&
        common < next.length &&
        current[common] == next[common]) {
      common++;
    }
    for (var i = current.length - 1; i >= common; i--) {
      out.write(current[i].$2);
    }
    for (var i = common; i < next.length; i++) {
      out.write(next[i].$1);
    }
    current = next;
  }

  // Delay whitespace until the next word. Only styles shared by both
  // neighbors continue over a gap ("**one *two* three**").
  final spaces = StringBuffer();
  for (var i = 0; i < fragments.length; i++) {
    var (text, tags) = fragments[i];
    final code = tags.any((t) => t.$1 == '`');
    // A literal operator next to new emphasis can become a delimiter or
    // even a code fence. Leave newly typed or pasted Markdown interpretable.
    if (protect && !code) {
      text = text.replaceAllMapped(_literalMarker, (m) => '\\' + m[0]!);
    }
    if (i == 0 && bullet != null && text.startsWith('•')) {
      text = bullet + text.substring(1);
    }
    final word = code ? text : text.trim();
    if (word.isEmpty) {
      spaces.write(text);
      continue;
    }
    final left = code ? 0 : text.length - text.trimLeft().length;
    spaces.write(text.substring(0, left));
    // ***x*** has two equivalent nestings. Keep common open tags outside
    // newly enabled ones, and prefer the style that continues to the right.
    if (tags.length > 1) {
      final shared = current.takeWhile(tags.contains).toList();
      final next = i + 1 < fragments.length
          ? fragments[i + 1].$2
          : const <_Tag>[];
      tags = [
        ...shared,
        for (final t in tags)
          if (!shared.contains(t) && next.contains(t)) t,
        for (final t in tags)
          if (!shared.contains(t) && !next.contains(t)) t,
      ];
    }
    if (spaces.isNotEmpty) {
      transition(current.takeWhile(tags.contains).toList());
      out.write(spaces);
      spaces.clear();
    }
    transition(tags);
    out.write(word);
    spaces.write(text.substring(left + word.length));
  }
  transition(const []);
  out.write(spaces);
  return out.toString();
}
