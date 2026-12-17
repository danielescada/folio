import 'package:flutter_test/flutter_test.dart';
import 'package:writer/library/library.dart';
import 'package:writer/review/review.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final pt = Library(), en = Library()..prefs['lang'] = 'en';
  Future<List<Finding>> issues(Library db, String body, Issue issue) =>
      analyzeText(
        body,
        3,
        issue.index,
        db,
        onParserError: () {
          if (const String.fromEnvironment('FOLIO_UDPIPE_LIB').isNotEmpty)
            fail('Model unavailable');
        },
      );

  test(
    'Clichés use exact UTF-16 ranges, longest phrase, typography and frequency',
    () async {
      for (final (db, body, first, last) in [
        (
          pt,
          "🌳 **Era uma vez**. A gota d’água! A   gota d'água. E viveram felizes para sempre.",
          "a gota d'água",
          'e viveram felizes para sempre',
        ),
        (
          en,
          "🌳 **Time flies**. It’s a small world. IT'S A\nSMALL WORLD! And they lived happily ever after.",
          "it's a small world",
          'and they lived happily ever after',
        ),
      ]) {
        final results = await issues(db, body, Issue.cliche);
        expect(results, hasLength(3));
        expect(results.first.word, first);
        expect(results.first.ranges.length, 2);
        expect(results.last.word, last);
        for (final f in results) {
          for (final hit in f.ranges) {
            expect(
              hit
                  .textInside(body)
                  .toLowerCase()
                  .replaceAll('’', "'")
                  .replaceAll(RegExp(r'\s+'), ' '),
              f.word,
            );
          }
        }
      }
      expect(
        await issues(
          pt,
          '`de repente`. Xera uma vez. Na calada\n\nda noite.',
          Issue.cliche,
        ),
        isEmpty,
      );
      expect(
        await issues(
          en,
          '`time flies`. Once upon a timetable. A leap\n\nof faith.',
          Issue.cliche,
        ),
        isEmpty,
      );
    },
  );

  test(
    'Clichés keep the longest complete expression in each language',
    () async {
      for (final (db, body, expected) in [
        (
          pt,
          'Lia engoliu em seco antes de responder. Depois, engoliu em seco antes de sair. '
              '— Água mole em pedra dura,\r\n  tanto bate até que fura!',
          [
            'engoliu em seco antes de responder',
            'engoliu em seco',
            'água mole em pedra dura, tanto bate até que fura',
          ],
        ),
        (
          en,
          'She gave me a smile that didn’t reach her eyes. '
              'Time flies when you’re having fun. Time flies when you’re busy. '
              '“When life gives you lemons, make lemonade.”',
          [
            "a smile that didn't reach her eyes",
            "time flies when you're having fun",
            'time flies',
            'when life gives you lemons, make lemonade',
          ],
        ),
      ]) {
        final results = await issues(db, body, Issue.cliche);
        expect(results.map((f) => f.word), expected);
        expect(results.every((f) => f.ranges.length == 1), isTrue);
      }
    },
  );

  test('Clichés group both forms of a plural possessive', () async {
    const body = "For old times' sake. For old times’ sake.";
    final hit = (await issues(en, body, Issue.cliche)).single;
    expect(hit.word, "for old times' sake");
    expect(hit.ranges.map((r) => r.textInside(body)), [
      "For old times' sake",
      'For old times’ sake',
    ]);
  });

  test(
    'Emphasis does not split issues or change their source indices',
    () async {
      for (final (db, issue, plain, marked) in [
        (pt, Issue.cliche, 'era uma vez', 'Era **uma** vez'),
        (en, Issue.cliche, 'once upon a time', 'Once _upon_ a time'),
        (pt, Issue.filler, 'de certa forma', 'de **certa** forma'),
        (en, Issue.filler, 'at this point in time', 'at *this point* in time'),
        (pt, Issue.illusion, 'livro livro', 'livro **livro**'),
        (pt, Issue.misused, 'por que', 'por *que*'),
      ]) {
        final input = '🌳 $plain. $marked!';
        final hit = (await issues(db, input, issue)).first;
        expect(hit.word, plain);
        expect(hit.ranges, hasLength(2));
        expect(hit.ranges.last.start, input.indexOf(marked));
        expect(
          hit.ranges.last.end,
          input.lastIndexOf(words.allMatches(marked).last[0]!) +
              words.allMatches(marked).last[0]!.length,
        );
      }
      expect(await issues(pt, 'Era `x` uma vez.', Issue.cliche), isEmpty);
      expect(
        await issues(en, 'Once **upon**\n\na time.', Issue.cliche),
        isEmpty,
      );
    },
  );

  test(
    'Clichés respect language, punctuation and paragraph boundaries',
    () async {
      const text =
          'O coração quase. Saiu pela boca. '
          'The door creaked, open. A smile that didn’t\n\nreach her eyes. '
          '`Quem vê cara, não vê coração`. `The door creaked open`.';
      for (final db in [pt, en]) {
        expect(await issues(db, text, Issue.cliche), isEmpty);
      }
      expect(await issues(pt, 'The door creaked open.', Issue.cliche), isEmpty);
      expect(
        await issues(en, 'Quem vê cara, não vê coração.', Issue.cliche),
        isEmpty,
      );
    },
  );

  test('Frequency first, then first appearance, without merging unrelated corrections', () async {
    final words = await analyzeText(
      'Book. Rain. Rain. Book. House. House. House.',
      2,
      WordClass.noun.index,
      en,
    );
    expect(words.map((f) => f.word), ['house', 'book', 'rain']);
    expect(words.first.ranges, hasLength(3));
    final problems = await issues(
      en,
      'Just maybe. Really, really. Maybe. REALLY.',
      Issue.filler,
    );
    expect(problems.map((f) => f.word), ['really', 'maybe', 'just']);
    final grammar = await analyzeText(
      'Eu vai. Nós vai. Nós vai. zzzzzxy zzzzzxy zzzzzxy',
      0,
      0,
      pt,
    );
    expect(grammar.first.word, 'zzzzzxy');
    expect(grammar.first.ranges, hasLength(3));
    expect(
      grammar.where((f) => f.suggestions.contains('vamos')).single.ranges,
      hasLength(2),
    );
    expect(
      grammar.where((f) => f.suggestions.contains('vou')).single.ranges,
      hasLength(1),
    );
    final phrases = await issues(
      en,
      'It was painted. It was written. It was written.',
      Issue.passive,
    );
    expect(phrases.first.word, 'was written');
    expect(phrases.first.ranges, hasLength(2));
  });

  test(
    'SVO opening filter counts subject phrases, punctuation and Markdown',
    () async {
      for (final (db, direct, later, article) in [
        (
          pt,
          '— **Ana** abriu a porta.',
          'Ontem, Ana abriu a porta.',
          'A menina leu o livro.',
        ),
        (
          en,
          '“**She** reads books.”',
          'Yesterday, she read a book.',
          'The little boy reads a book.',
        ),
      ]) {
        db.prefs['svoStartOnly'] = 'no';
        expect(await issues(db, later, Issue.svo), isNotEmpty, reason: later);
        db.prefs['svoStartOnly'] = 'yes';
        expect(await issues(db, later, Issue.svo), isEmpty, reason: later);
        for (final s in [direct, article]) {
          expect(await issues(db, s, Issue.svo), hasLength(1), reason: s);
        }
        final same = await issues(
          db,
          '$direct ${direct.replaceAll("**", "")}',
          Issue.svo,
        );
        expect(same.single.ranges, hasLength(2));
        final combined = await issues(db, '$later $article', Issue.svo);
        expect(combined, hasLength(1));
        expect(combined.single.ranges.single.start, greaterThan(later.length));
        db.prefs.remove('svoStartOnly');
      }
    },
  );

  test('Clear pronouns, coordinated subjects and contextual demonstratives stay unmarked', () async {
    for (final (db, examples) in [
      (
        pt,
        [
          'Maria abriu a porta. Ela saiu.',
          'O menino leu o livro. Ele gostou.',
          'Ana encontrou João. Ela sorriu. Ele assentiu.',
          'A mulher encontrou o filho. Ela o abraçou.',
          'Ana e Maria chegaram. Elas saíram.',
          'A professora pegou a caneta e a carta. Ela escreveu.',
          'Ana entrou. Ela se sentou. Ela sorriu.',
          'O trem partiu. Isso aconteceu ontem.',
          'Quando ela chegou, Ana abriu a porta.',
          'Maria mora em Lisboa. Ela voltou ontem.',
          'Ana saiu. Chovia. Ela voltou.',
        ],
      ),
      (
        en,
        [
          'Mary opened the door. She left.',
          'The woman opened the book. She read it.',
          'Alice and Bob arrived. They sat down.',
          'Alice met John. She smiled.',
          'I know that he left. That is fine.',
          'It was raining. It was late. It is time to go.',
          'It seems that she left.',
          'This book is hers. Her mother was reading.',
          'The train left. This was unexpected.',
          'When she arrived, Alice opened the door.',
          'Alice returned to the house. She was tired. She went to bed.',
          'Mary lives in London. She loves it.',
          'Alice left. It was dark. She came back.',
        ],
      ),
    ]) {
      for (final s in examples) {
        expect(await issues(db, s, Issue.loose), isEmpty, reason: s);
      }
    }
  });

  test(
    'Unanchored openings and competing characters still get flagged',
    () async {
      for (final (db, s, word) in [
        (pt, 'Isso aconteceu.', 'Isso'),
        (pt, 'Ele saiu. Ele voltou.', 'Ele'),
        (pt, 'Ana viu Maria. Ela sorriu.', 'Ela'),
        (pt, 'João conversou com Pedro. Ele saiu.', 'Ele'),
        (pt, 'Ana encontrou Maria e disse que ela voltaria.', 'ela'),
        (en, 'This is important.', 'This'),
        (en, 'She arrived. She sat down.', 'She'),
        (en, 'Alice handed the letter to Mary. She ran away.', 'She'),
        (en, 'John told Paul that he was late.', 'he'),
        (en, 'The girl met the woman. She laughed.', 'She'),
      ]) {
        final results = await issues(db, s, Issue.loose);
        expect(results, hasLength(1), reason: s);
        expect(results.single.ranges.single.textInside(s), word, reason: s);
      }
    },
  );
}
