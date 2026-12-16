import 'dart:math' as math;
import 'dart:ui' show TextRange;

final words = RegExp(r"[\p{L}\p{M}]+(?:['’-][\p{L}\p{M}]+)*", unicode: true);
// Replace non-prose spans with an opaque marker of the same UTF-16 length.
// A regular space would let a correction span a URL and delete it.
final _fence = RegExp(r'^ {0,3}(\x60{3,}|~{3,})(.*)$');
final _nonProse = RegExp(
  r'(?<!\x60)(\x60+)(?!\x60)[^\n]*?\1(?!\x60)'
  r'|(?<=\])\((?:[^()\r\n]|\([^()\r\n]*\))*\)'
  r'|https?://[^\s<>]*[^\s<>.,!?;:)\]]',
  caseSensitive: false,
);
String _hidden(int length) => '\uFFFC' * length;

String proseText(String source) {
  if (!source.contains(_possibleMarkup)) return source;
  final out = StringBuffer();
  String? fence;
  int start = 0;
  while (start < source.length) {
    final nl = source.indexOf('\n', start);
    final end = nl < 0 ? source.length : nl;
    final line = source.substring(start, end);
    final marker = _fence.firstMatch(line.trimRight());
    if (fence != null || marker != null) {
      out.write(_hidden(line.length));
      if (fence == null) {
        fence = marker![1]!;
      } else if (marker != null &&
          marker[1]!.startsWith(fence) &&
          marker[2]!.isEmpty) {
        fence = null;
      }
    } else {
      out.write(
        line.replaceAllMapped(_nonProse, (m) => _hidden(m.end - m.start)),
      );
    }
    if (nl < 0) break;
    out.write('\n');
    start = end + 1;
  }
  return out.toString();
}

final _possibleMarkup = RegExp(
  r'\x60|~~~|\]\(|https?://',
  caseSensitive: false,
);

class Token {
  Token(RegExpMatch m) : start = m.start, end = m.end, raw = m[0]!;
  final int start, end;
  final String raw;
  late final String key = raw.toLowerCase().replaceAll('’', "'");
  bool get capitalized => raw[0] != raw[0].toLowerCase();
  TextRange get range => TextRange(start: start, end: end);
}

class Sentence {
  Sentence(this.tokens, this.end);
  final List<Token> tokens;
  final int end;
  int get count => tokens.length;
  int get start => tokens.first.start;
  TextRange get range => TextRange(start: start, end: end);
}

final _break = RegExp(r'[.?!…]+[”’»")\]]*|\r?\n\s*\r?\n|\r?\n(?=[#>*-])');
const _abbreviated = {
  'mr',
  'mrs',
  'ms',
  'dr',
  'dra',
  'sr',
  'sra',
  'prof',
  'st',
  'jr',
  'vs',
  'ex',
  'pág',
  'fig',
};

// Work on the original UTF-16 offsets, so accents, emoji and Markdown never
// shift a selection. A soft line wrap by itself doesn't end a sentence.
Iterable<Sentence> sentences(String text) sync* {
  var line = <Token>[];
  for (final match in words.allMatches(text)) {
    final token = Token(match);
    if (line.isNotEmpty) {
      final last = line.last;
      final gap = text.substring(last.end, token.start);
      final stop = _break.firstMatch(gap);
      final abbreviation =
          stop != null &&
          stop[0] == '.' &&
          !gap.contains('\n\n') &&
          (_abbreviated.contains(last.key) ||
              (last.raw.length == 1 &&
                  last.capitalized &&
                  token.capitalized &&
                  !{'a', 'o', 'i'}.contains(last.key)));
      if (stop != null && !abbreviation) {
        yield Sentence(
          line,
          last.end + (stop[0]!.startsWith(RegExp(r'\s')) ? 0 : stop.end),
        );
        line = [];
      }
    }
    line.add(token);
  }
  if (line.isNotEmpty) yield Sentence(line, text.trimRight().length);
}

final _ptVowels = RegExp(
  r'ões|ães|ãos?|õe|ãe|[aáâeéêoóôu]i|[aáâeéêioóô]u|[aeiouáéíóúêôâãõüà]',
);
final _quietU = RegExp(r'(?<=[qg])u(?=[eiéíê])');
final _enVowels = RegExp(r'[aeiouy]+');
final _silentE = RegExp(r'[^aeiouy]e$');
final _syllabicLe = RegExp(r'[^aeiouy]le$');
final _silentEd = RegExp(r'[^aeiouytd]ed$');
final _silentEs = RegExp(r'(?<![sxz]|ch|sh|ge|ce|[^aeiouy]le)es$');

int syllables(String word, bool pt) {
  if (pt)
    return math.max(
      1,
      _ptVowels.allMatches(word.replaceAll(_quietU, '')).length,
    );
  var n = _enVowels.allMatches(word).length;
  if ((_silentE.hasMatch(word) && !_syllabicLe.hasMatch(word)) ||
      _silentEd.hasMatch(word) ||
      _silentEs.hasMatch(word))
    n--;
  return math.max(1, n);
}

class ReadingStats {
  const ReadingStats(
    this.wordCount,
    this.sentenceCount,
    this.syllableCount,
    this.pt,
  );
  final int wordCount, sentenceCount, syllableCount;
  final bool pt;

  // Flesch Reading Ease, with the Brazilian adjustment by Martins et al.
  double? get score => wordCount == 0 || sentenceCount == 0
      ? null
      : (pt ? 248.835 : 206.835) -
            1.015 * wordCount / sentenceCount -
            84.6 * syllableCount / wordCount;

  factory ReadingStats.fromText(String text, bool pt) {
    final counts = <String, int>{};
    var total = 0, lines = 0, beats = 0;
    for (final s in sentences(proseText(text))) {
      lines++;
      total += s.count;
      for (final w in s.tokens) {
        beats += counts.putIfAbsent(w.key, () => syllables(w.key, pt));
      }
    }
    return ReadingStats(total, lines, beats, pt);
  }
}
