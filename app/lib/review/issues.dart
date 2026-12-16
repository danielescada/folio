part of 'review.dart';

RegExp _pattern(String source) => RegExp(
  r"(?<![\p{L}\p{M}])(?:" + source + r")(?![\p{L}\p{M}])",
  unicode: true,
  caseSensitive: false,
);

const _fillers = [
  'na verdade|de certa forma|de certa maneira|de alguma forma|por assim dizer|por assim falar|digamos assim|de fato|quer dizer|ou seja|meio que|tipo assim|basicamente|literalmente|simplesmente|realmente|muito|bastante|apenas|praticamente|talvez|certamente|provavelmente|tipo|assim',
  'as a matter of fact|at this point in time|you know|i mean|kind of|sort of|in fact|a little bit|a bit|more or less|so to speak|basically|literally|simply|really|very|just|quite|rather|actually|pretty|perhaps|maybe|somewhat|probably|extremely|totally|almost',
];
const _passive = [
  r'(?:é|são|era|eram|foi|foram|fui|fomos|será|serão|seria|seriam|seja|sejam|fosse|fossem|ser|sendo|sido)\s+(?:(?:\p{L}+mente|já|também|não|muito)\s+){0,2}(?:\p{L}{2,}(?:ad|id)[oa]s?|(?:feit|dit|vist|escrit|post|abert|mort|pres|pag|lid|descobert|cobert|aceit|ganh|escolhid|impress|quebr|compost|expuls)[oa]s?|entregues?)',
  r"(?:am|is|are|was|were|be|been|being|got|gets?|isn['’]t|aren['’]t|wasn['’]t|weren['’]t)\s+(?:(?:\p{L}+ly|not|never|already|also|just)\s+){0,2}(?:\p{L}{2,}ed|written|seen|made|built|eaten|taken|given|known|held|lost|read|sold|chosen|bought|sent|found|stolen|broken|told|brought|caught|sung|shown|drawn|taught|done|heard|left|put|thrown|cut|won|driven|kept|forgotten|hidden|grown|paid|worn)",
];

List<Finding> _issues(String text, bool pt, Issue issue) {
  final grouped = <Object, Finding>{};
  void add(TextRange range, {String? note, String? label}) {
    final w = range.textInside(text).toLowerCase();
    grouped
        .putIfAbsent((
          w,
          note,
          label,
        ), () => Finding(w, tone: issue.index, note: note, label: label))
        .ranges
        .add(range);
  }

  final lang = pt ? 0 : 1;
  switch (issue) {
    case Issue.cliche:
    case Issue.filler:
    case Issue.passive:
      final source = issue == Issue.cliche
          ? cliches
          : issue == Issue.passive
          ? _passive
          : _fillers;
      for (final m in _pattern(source[lang]).allMatches(text)) {
        add(TextRange(start: m.start, end: m.end));
      }
    case Issue.illusion:
      final tokens = words.allMatches(text).map(Token.new).toList();
      for (var i = 0; i + 1 < tokens.length; i++) {
        // Compare adjacent runs of one to four words. Never cross punctuation.
        for (var n = 1; n <= 4 && i + 2 * n <= tokens.length; n++) {
          var same = true;
          for (var j = 0; j < 2 * n - 1; j++) {
            final a = tokens[i + j], b = tokens[i + j + 1];
            if ((j < n && a.key != tokens[i + j + n].key) ||
                !_space.hasMatch(text.substring(a.end, b.start))) {
              same = false;
              break;
            }
          }
          if (same) {
            add(
              TextRange(start: tokens[i].start, end: tokens[i + 2 * n - 1].end),
            );
            i += 2 * n - 1;
            break;
          }
        }
      }
    case Issue.misused:
      final warnings = pt
          ? {
              'mais|mas': '“Mais” indica quantidade. “Mas” introduz contraste.',
              'mal|mau': '“Mal” se opõe a “bem” e “mau” a “bom”.',
              'onde|aonde': 'Use “aonde” quando o verbo de movimento pedir a preposição “a”.',
              'há|a cerca de|acerca de':
                  'Confira se há tempo decorrido, distância ou assunto.',
              'por que|porque|por quê|porquê':
                  'Confira se há pergunta, explicação ou substantivo.',
              'trás|traz':
                  '“Trás” indica posição. “Traz” é uma forma de trazer.',
              'a fim|afim':
                  '“A fim de” indica finalidade. “Afim” indica semelhança.',
              'senão|se não': 'Use “se não” em uma condição e “senão” para uma alternativa.',
              'concerto|conserto': '“Concerto” é uma apresentação musical. “Conserto” é um reparo.',
            }
          : {
              "your|you['’]re":
                  '“Your” indicates possession. “You’re” means “you are”.',
              "its|it['’]s": '“Its” indicates possession. “It’s” means “it is” or “it has”.',
              "there|their|they['’]re":
                  'Check location, possession or “they are”.',
              "whose|who['’]s": '“Whose” indicates possession. “Who’s” means “who is” or “who has”.',
              'affect|effect': '“Affect” usually describes a change. “Effect” often names the result.',
              'then|than': 'Use “then” for time and “than” for comparison.',
              'loose|lose': '“Loose” usually means not tight. “Lose” means to misplace or fail to win.',
              'too|two|to': 'Check degree or addition, number, or direction and infinitives.',
              'accept|except':
                  '“Accept” means to receive. “Except” signals an exclusion.',
              'lay|lie': '“Lay” takes an object in the present tense. “Lie” can mean to recline.',
            };
      for (final e in warnings.entries) {
        for (final m in _pattern(e.key).allMatches(text)) {
          add(
            TextRange(start: m.start, end: m.end),
            note: e.value,
          );
        }
      }
    case Issue.loose:
      final personal = pt
          ? const {'ele', 'ela', 'eles', 'elas'}
          : const {'he', 'she', 'they', 'it', 'him', 'her', 'them'};
      final vague = pt
          ? const {'isso', 'isto', 'aquilo'}
          : const {'this', 'that', 'these', 'those'};
      var previous = 0;
      for (final sentence in sentences(text)) {
        var candidates = 0;
        final ts = sentence.tokens;
        for (final (i, word) in ts.indexed) {
          final w = word.key;
          final next = i + 1 < ts.length ? ts[i + 1].key : '';
          final alone = vague.contains(w) && (next.isEmpty || _verb(next, pt));
          final dummy =
              !pt &&
              w == 'it' &&
              i == 0 &&
              ts
                  .take(4)
                  .any(
                    (token) => const {
                      'rain',
                      'rains',
                      'raining',
                      'snowing',
                      'late',
                      'early',
                      'cold',
                      'dark',
                      'hot',
                      'sunny',
                    }.contains(token.key),
                  );
          if (alone ||
              personal.contains(w) &&
                  !dummy &&
                  (candidates == 0 ? previous : candidates) != 1) {
            add(
              word.range,
              note: pt
                  ? 'Está claro a quem ou a que este pronome se refere?'
                  : 'Is it clear who or what this pronoun refers to?',
            );
          }
          if (_classify(ts, i, pt).contains(WordClass.noun)) candidates++;
        }
        previous = candidates;
      }
    case Issue.svo:
      for (final s in sentences(text)) {
        final ts = s.tokens;
        final tags = [for (var i = 0; i < ts.length; i++) _classify(ts, i, pt)];
        for (var v = 1; v + 1 < ts.length; v++) {
          if (!tags[v].contains(WordClass.verb)) continue;
          int subject = v - 1, object = v + 1;
          while (subject > 0 && tags[subject].contains(WordClass.adverb)) {
            subject--;
          }
          if (!tags[subject].contains(WordClass.noun) &&
              !tags[subject].contains(WordClass.pronoun))
            continue;
          if (const {
            'is',
            'are',
            'was',
            'were',
            'am',
            'be',
            'é',
            'são',
            'era',
            'eram',
            'foi',
            'está',
            'estão',
          }.contains(ts[v].key))
            continue;
          while (object < ts.length &&
              (tags[object].contains(WordClass.article) ||
                  tags[object].contains(WordClass.adjective) ||
                  tags[object].contains(WordClass.adverb))) {
            object++;
          }
          if (object == ts.length ||
              !tags[object].contains(WordClass.noun) &&
                  !tags[object].contains(WordClass.pronoun))
            continue;
          final range = TextRange(
            start: ts[subject].start,
            end: ts[object].end,
          );
          if (RegExp(r'[,;:]').hasMatch(range.textInside(text))) continue;
          add(
            range,
            label: [ts[subject].raw, ts[v].raw, ts[object].raw].join(' · '),
            note: pt
                ? 'Sujeito · verbo · objeto. Confira a variedade das estruturas.'
                : 'Subject · verb · object. Check for variety in sentence structure.',
          );
          v = object;
        }
      }
  }
  return grouped.values.toList()
    ..sort((a, b) => a.ranges.first.start.compareTo(b.ranges.first.start));
}
