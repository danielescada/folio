part of 'review.dart';

// Use the same paragraph rule as reading statistics. A soft line wrap is
// prose, while a blank line, heading, quotation or list item starts a block.
final _newParagraph = RegExp(
  r'\r?\n(?:[ \t]*\r?\n|(?=[ \t]*(?:#{1,6}|>|[-+*]|\d{1,9}\.)[ \t]))',
);
Iterable<Sentence> _paragraphs(String text) sync* {
  var current = <Token>[];
  for (final m in words.allMatches(text)) {
    final token = Token(m);
    if (current.isNotEmpty &&
        _newParagraph.hasMatch(text.substring(current.last.end, token.start))) {
      yield Sentence(current, current.last.end);
      current = [];
    }
    current.add(token);
  }
  if (current.isNotEmpty) yield Sentence(current, current.last.end);
}

List<Finding> _paragraphLengths(
  String text,
  String original,
  LengthFilter filter,
  bool pt,
) {
  final blocks = _paragraphs(text).toList();
  final matches = <int>{};
  for (final (i, b) in blocks.indexed) {
    final n = b.count;
    if (filter == LengthFilter.longParagraph && n >= 120 ||
        filter == LengthFilter.shortParagraph && n <= 10)
      matches.add(i);
    if (filter == LengthFilter.paragraphRhythm && i >= 2) {
      final sizes = [blocks[i - 2].count, blocks[i - 1].count, n]..sort();
      if (sizes.last - sizes.first <= math.max(2, sizes.first * .1))
        matches.addAll([i - 2, i - 1, i]);
    }
  }
  return [
    for (final i in matches)
      Finding(
        blocks[i].range.textInside(original),
        tone: i % 2,
        label: '¶${i + 1} · ${blocks[i].count} ${pt ? 'palavras' : 'words'}',
      )..ranges.add(blocks[i].range),
  ];
}

List<Finding> _repetitions(
  String text,
  bool pt,
  UdDocument? syntax,
  bool hideCommon,
  String scope,
) {
  final ignored = _common[pt ? 0 : 1];
  final groups = <String, Finding>{};
  final lemmas = syntax == null ? null : _lemmas(syntax, pt);
  final distance = const {'50': 50, '100': 100, '250': 250}[scope];
  final last = <String, ({int index, int block, TextRange range})>{};
  var index = 0, block = 0, end = 0;
  for (final m in words.allMatches(text)) {
    final token = Token(m);
    // Count *all* words in a window, even when common words are hidden.
    index++;
    if (scope == 'paragraph' &&
        _newParagraph.hasMatch(text.substring(end, m.start)))
      block++;
    end = m.end;
    final w = lemmas?[token.range] ?? token.key;
    if (hideCommon &&
        (token.key.length < 3 ||
            ignored.contains(token.key) ||
            ignored.contains(w)))
      continue;
    final previous = last[w];
    last[w] = (index: index, block: block, range: token.range);
    if (previous == null ||
        previous.block != block ||
        distance != null && index - previous.index > distance)
      continue;
    final hits = groups.putIfAbsent(w, () => Finding(w)).ranges;
    if (hits.isEmpty || hits.last != previous.range) hits.add(previous.range);
    hits.add(token.range);
  }
  return [
    for (final (i, g) in _byFrequency(groups.values).indexed)
      Finding(g.word, tone: i)..ranges.addAll(g.ranges),
  ];
}

// Narrative filters mediate an observation through the viewpoint character.
// Restrict ambiguous perception verbs to explicit clauses. Avoid imperatives,
// ordinary direct objects and idioms such as "I see" or "eu vi o mar".
const _filters = [
  'percebi que|percebeu que|percebemos que|notei que|notou que|reparei que|reparou que|senti que|sentiu que|vi que|viu que|ouvi que|ouviu que|pensei que|pensou que|imaginei que|imaginou que|dei por mim|deu por si|pude ver|podia ver|podia ouvir|consegui ouvir|conseguiu ver',
  'noticed that|realized that|realised that|felt that|saw that|heard that|thought that|knew that|imagined that|could see|could hear|could feel|could smell|became aware of|found myself|found herself|found himself',
];
const _redundancies = [
  'subir para cima|subiu para cima|descer para baixo|desceu para baixo|entrar para dentro|entrou para dentro|sair para fora|saiu para fora|elo de ligação|certeza absoluta|consenso geral|acabamento final|surpresa inesperada|planejar antecipadamente|há anos atrás|repetir novamente|repetiu novamente|duas metades iguais|voltar atrás de novo|adiar para depois|ambos os dois',
  'advance planning|added bonus|absolutely essential|basic fundamentals|brief summary|close proximity|completely unanimous|each and every|end result|exact same|final outcome|first began|free gift|future plans|past history|personal opinion|plan ahead in advance|repeat again|repeated again|return back|returned back|unexpected surprise|unnecessary duplication|very unique',
];
void _openings(String text, _IssueMatches grouped) {
  final run = <Token>[];
  int end = 0;
  for (final s in sentences(text)) {
    final first = s.tokens.first;
    final gap = text.substring(end, first.start);
    end = s.end;
    if (run.isNotEmpty &&
        (run.last.key != first.key || _newParagraph.hasMatch(gap)))
      run.clear();
    if (RegExp(r'''[“"«—]\s*$''').hasMatch(gap)) {
      run.clear();
      continue;
    }
    run.add(first);
    if (run.length == 3) {
      for (final t in run) grouped.add(t.range);
    } else if (run.length > 3) {
      grouped.add(first.range);
    }
  }
}
