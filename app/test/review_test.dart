import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:writer/library/library.dart';
import 'package:writer/main.dart';
import 'package:writer/editor/manuscript.dart';
import 'package:writer/review/review.dart';

import 'widget_test.dart' show example;

// Flutter's simulated clock can advance ten minutes while the native model
// is still starting. Give real isolate messages a chance to arrive and still
// require the model to succeed when the native suite is requested.
Future<void> settleReview(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  for (
    var attempt = 0;
    attempt < 400 &&
        find.byType(CircularProgressIndicator).evaluate().isNotEmpty;
    attempt++
  ) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
  expect(find.byType(CircularProgressIndicator), findsNothing);
  await tester.pumpAndSettle();
  if (const String.fromEnvironment('FOLIO_UDPIPE_LIB').isNotEmpty) {
    expect(find.byTooltip('Basic review'), findsNothing);
    expect(find.byTooltip('Revisão básica'), findsNothing);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final pt = Library(), en = Library()..prefs['lang'] = 'en';

  test(
    'Typographic apostrophes, accent combinations and typing slips',
    () async {
      const combined = 'corac\u0327a\u0303o';
      final errors = await dictionaryCheck('pt', [
        'Coracao',
        'ACUCAR',
        'portugues',
        combined,
        'Não',
      ]);
      expect(errors['Coracao'], contains('Coração'));
      expect(errors['ACUCAR'], contains('AÇÚCAR'));
      expect(errors['portugues'], contains('português'));
      expect(errors.keys, isNot(contains(combined)));
      expect(errors.keys, isNot(contains('Não')));
      final english = await dictionaryCheck('en', [
        'I’m',
        'don’t',
        'we’re',
        'Teh',
        'WROLD',
      ]);
      expect(english.keys, unorderedEquals(['Teh', 'WROLD']));
      expect(english['Teh']!.first, 'The');
      expect(english['WROLD'], contains('WORLD'));
      const body = 'Coração. $combined!';
      final hit = (await analyzeText(body, 1, 0, pt)).single;
      expect(hit.word, 'coração');
      expect(hit.ranges.last.textInside(body), combined);
      expect(hit.ranges.first.textInside(body), 'Coração');
    },
  );

  test('Paragraphs and code separate prose and lexical illusions', () async {
    expect(
      await analyzeText('Casa.\n\nCasa', 3, Issue.illusion.index, pt),
      isEmpty,
    );
    expect(
      await analyzeText('Casa\n\nCasa', 3, Issue.illusion.index, pt),
      isEmpty,
    );
    expect(grammar('Livro\n\nlivro', true), isEmpty);
    expect(
      grammar('An honest man. An honor. A unicorn. A unique day.', false),
      isEmpty,
    );
    expect(
      ReadingStats.fromText(
        '1. A casa\n2. O dia\n3. O mar',
        true,
      ).sentenceCount,
      3,
    );
    expect(ReadingStats.fromText('Leia\n*este* livro.', true).sentenceCount, 1);
    const tail = 'Texto.\n\n```\nExemplo\n```';
    expect(sentences(proseText(tail)).single.range.textInside(tail), 'Texto.');
  });

  test(
    'Masked Markdown never changes UTF-16 offsets or links across code',
    () async {
      const text =
          '🌳 [A lua](https://exemplo.test/lua_(nova)) e a lua.\r\n'
          '~~~txt\r\nnós vai. lua lua.\r\n~~~\r\n'
          'Fim \x60um exemplo\x60 fim.';
      final prose = proseText(text);
      expect(prose.length, text.length);
      expect(prose.indexOf('Fim'), text.indexOf('Fim'));
      expect(ReadingStats.fromText(text, true).wordCount, 7);
      expect(grammar(prose, true), isEmpty);
      final repeated = await analyzeText(text, 1, 0, pt);
      expect(repeated.map((f) => f.word), ['lua', 'fim']);
      expect(repeated.first.ranges.map((r) => r.textInside(text)), [
        'lua',
        'lua',
      ]);
      expect(
        ReadingStats.fromText(
          'Acesse https://example.org/word.',
          false,
        ).wordCount,
        1,
      );
      expect(proseText('Ele **escreveu** aqui.'), 'Ele **escreveu** aqui.');
    },
  );
  test('Basic offline rules also respect questions with auxiliaries', () {
    expect(
      grammar('Could he come? Did she sing? Does the boy play?', false),
      isEmpty,
    );
  });

  test('Flesch coefficients, abbreviations, Unicode and syllables', () {
    expect(const ReadingStats(100, 5, 150, false).score, closeTo(59.635, .001));
    expect(const ReadingStats(100, 5, 150, true).score, closeTo(101.635, .001));
    expect(ReadingStats.fromText('***', true).score, isNull);
    final stats = ReadingStats.fromText('Dr. Silva veio! E você? Sim…', true);
    expect(stats.sentenceCount, 3);
    expect(stats.wordCount, 6);
    expect(syllables('coração', true), 3);
    expect(syllables('saúde', true), 3);
    expect(syllables('table', false), 2);
    expect(syllables('write', false), 1);
    expect(
      ReadingStats.fromText('The cat sat. A dog ran!', false).syllableCount,
      6,
    );
  });

  test('Agreement and concision in both languages preserve case and offsets', () {
    final cases = [
      (
        'Nós vai. As menina. Um casa. Gatas bonito. Fazem dois anos. Para mim escrever. Subir para cima.',
        true,
        [
          'vamos',
          'As meninas',
          'Uma casa',
          'bonitas',
          'Faz',
          'Para eu',
          'Subir',
        ],
      ),
      (
        "She go. They is. He don't. A apple. In order to sleep. The boy run. We was.",
        false,
        ['goes', 'are', "doesn't", 'An', 'To', 'runs', 'were'],
      ),
    ];
    for (final (text, language, expected) in cases) {
      final found = grammar(text, language);
      expect(found.map((f) => f.suggestions.single), expected);
      for (final f in found) {
        expect(f.note, isNotNull);
        expect(f.ranges.single.textInside(text), f.word);
      }
    }
    expect(
      grammar(
        'Nós vamos. Os livros estão abertos. Elas escrevem cartas. O dia é lindo.',
        true,
      ),
      isEmpty,
    );
    expect(
      grammar(
        'She goes. We are here. He was right. They read an interesting book.',
        false,
      ),
      isEmpty,
    );
  });

  test(
    'Spelling includes dictionary results and agreement suggestions',
    () async {
      for (final (db, phrase, correction) in [
        (en, 'She walk. zzzzzxy', 'walks'),
        (pt, 'Eles vai. zzzzzxy', 'vão'),
      ]) {
        final found = await analyzeText(phrase, 0, 0, db);
        expect(found.any((f) => f.word == 'zzzzzxy' && f.note == null), isTrue);
        expect(found.any((f) => f.suggestions.contains(correction)), isTrue);
      }
    },
  );

  test('Repetitions support unfiltered short words and case folding', () async {
    final db = Library()..prefs['lang'] = 'en';
    const text = 'He said she saw the sun. He said she saw the **sun**!';
    final filtered = await analyzeText(text, 1, 0, db);
    expect(filtered.map((f) => f.word), ['said', 'saw', 'sun']);
    expect(filtered.map((f) => f.tone).toSet().length, 3);
    db.prefs['hideCommon'] = 'no';
    expect((await analyzeText(text, 1, 0, db)).map((f) => f.word), [
      'he',
      'said',
      'she',
      'saw',
      'the',
      'sun',
    ]);
  });

  test('Proper names, linking verbs and misleading suffixes', () async {
    final found = await analyzeText(
      'Quando Clara chegou, ela falou calmamente.',
      2,
      0,
      pt,
      classes: WordClass.values.toSet(),
    );
    final verbs = found
        .where((f) => f.tone == WordClass.verb.index)
        .map((f) => f.word);
    expect(verbs, ['chegou', 'falou']);
    expect(
      found.singleWhere((f) => f.word == 'clara').tone,
      WordClass.noun.index,
    );
    expect(
      found.singleWhere((f) => f.word == 'calmamente').tone,
      WordClass.adverb.index,
    );
    expect(grammar('As meninas estão cansado.', true).single.suggestions, [
      'cansadas',
    ]);
    expect(grammar('Elas são felizes.', true), isEmpty);
    expect(grammar('These book is long.', false).first.suggestions, ['This']);
  });

  test('Seven word classes can be combined, isolated and overlap', () async {
    for (final (db, text, words) in [
      (
        pt,
        'Ela canta e o gato preto corre rapidamente.',
        ['gato', 'ela', 'canta', 'rapidamente', 'preto', 'e', 'o'],
      ),
      (
        en,
        'She sings and the little dog runs quickly.',
        ['dog', 'she', 'sings', 'quickly', 'little', 'and', 'the'],
      ),
    ]) {
      final all = await analyzeText(
        text,
        2,
        0,
        db,
        classes: WordClass.values.toSet(),
      );
      for (final (i, w) in words.indexed) {
        expect(all.any((f) => f.tone == i && f.word == w), isTrue, reason: w);
        final one = await analyzeText(text, 2, i, db);
        expect(one.map((f) => f.tone).toSet(), {i});
      }
    }
    final both = await analyzeText(
      'fast',
      2,
      0,
      en,
      classes: {WordClass.adverb, WordClass.adjective},
    );
    expect(both.length, 2);
    expect(both.first.ranges.single, both.last.ranges.single);
  });

  test(
    'Potential issues use separate bilingual filters and exact source ranges',
    () async {
      for (final (db, cases) in [
        (
          pt,
          [
            'Era uma vez',
            'realmente',
            'foi escrita',
            'Isso aconteceu',
            'mau',
            'a casa a casa',
            'Maria abriu a porta',
            'percebeu que',
            'elo de ligação',
            'Ela tentou. Ela caiu. Ela voltou',
          ],
        ),
        (
          en,
          [
            'Once upon a time',
            'really',
            'was carefully written',
            'This is important',
            'their',
            'the\nthe',
            'She reads books',
            'noticed that',
            'free gift',
            'She tried. She fell. She returned',
          ],
        ),
      ]) {
        for (final issue in Issue.values) {
          final text = '🌳 **' + cases[issue.index] + '**.';
          final found = await analyzeText(text, 3, issue.index, db);
          expect(found, isNotEmpty, reason: text);
          final hit = found.first.ranges.first.textInside(text);
          if (issue == Issue.openings) {
            expect(hit, db.pt ? 'Ela' : 'She');
            expect(found.first.ranges, hasLength(3));
          } else if (issue == Issue.loose) {
            expect(hit, db.pt ? 'Isso' : 'This');
          } else {
            expect(hit, cases[issue.index], reason: issue.name);
          }
          if (issue == Issue.svo)
            expect(found.first.label!.split(' · ').length, 3);
        }
      }
      expect(
        await analyzeText('She came. She left.', 3, Issue.illusion.index, en),
        isEmpty,
      );
      expect(
        await analyzeText('The dog chased a cat.', 3, Issue.passive.index, en),
        isEmpty,
      );
      expect(
        await analyzeText(
          'Ana viu Maria. Ela sorriu.',
          3,
          Issue.loose.index,
          pt,
        ),
        isNotEmpty,
      );
    },
  );

  test(
    'Length filters include ties, adjacent equal counts and slow variation',
    () async {
      final long = List.filled(30, 'sim').join(' ');
      final text = 'Olá! Um dia. Bom dia. Você também veio? $long.';
      Future<List<String>> hits(LengthFilter f) async => (await analyzeText(
        text,
        4,
        f.index,
        pt,
      )).map((m) => m.ranges.single.textInside(text)).toList();
      expect(await hits(LengthFilter.long), ['$long.']);
      expect(await hits(LengthFilter.shortest), ['Olá!']);
      expect(await hits(LengthFilter.longest), ['$long.']);
      expect(await hits(LengthFilter.equal), ['Um dia.', 'Bom dia.']);
      expect(await hits(LengthFilter.rhythm), await hits(LengthFilter.short));
      expect(await hits(LengthFilter.rhythm), hasLength(4));
      expect(await analyzeText('', 4, LengthFilter.longest.index, pt), isEmpty);
    },
  );

  testWidgets('Accept a local grammar suggestion without changing Markdown', (
    tester,
  ) async {
    final db = await example();
    db.note['body'] = '**Hoje** nós vai. Eu vou.';
    await tester.runAsync(
      () => dictionaryCheck('pt', ['Hoje', 'nós', 'vai', 'Eu', 'vou']),
    );
    await tester.pumpWidget(Folio(db));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ortografia e gramática'));
    for (var i = 0; i < 50 && find.text('vai').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
    }
    await tester.tap(find.text('vai'));
    await tester.pumpAndSettle();
    expect(db.note['body'], '**Hoje** nós vai. Eu vou.');
    await tester.tap(find.text('vamos'));
    // Closing the dialog schedules a second dictionary check on a worker.
    // Observe the edit before the next debounced check starts.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(db.note['body'], '**Hoje** nós vamos. Eu vou.');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Repeated words have distinct colors, isolate, cycle and reset', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1350, 800);
    tester.view.devicePixelRatio = 1;
    final db = await example();
    final field = find.byKey(const ValueKey('body'));
    const text = '🌳 **Lua** e sol. Lua e sol.';
    db.note['body'] = text;
    await tester.pumpWidget(Folio(db));
    await tester.pumpAndSettle();
    final controller =
        tester.widget<TextField>(field).controller! as Manuscript;
    Set<Color> colors() {
      final span = controller.buildTextSpan(
        context: tester.element(field),
        withComposing: true,
      );
      expect(span.toPlainText(), text);
      return span.children!
          .map((s) => s.style?.backgroundColor)
          .whereType<Color>()
          .toSet();
    }

    await tester.tap(find.byTooltip('Repetições'));
    await tester.pumpAndSettle();
    expect(colors(), hasLength(2));
    await tester.tap(find.text('lua × 2'));
    await tester.pumpAndSettle();
    expect(colors(), hasLength(1));
    expect(controller.selection.start, text.indexOf('Lua'));
    await tester.tap(find.text('lua × 2'));
    await tester.pumpAndSettle();
    expect(controller.selection.start, text.lastIndexOf('Lua'));
    await tester.tap(find.byTooltip('Mostrar todas'));
    await tester.pumpAndSettle();
    expect(colors(), hasLength(2));
    await tester.tap(find.byTooltip('Ocultar palavras comuns'));
    await tester.pumpAndSettle();
    expect(db.prefs['hideCommon'], 'no');
    expect(colors(), hasLength(3));
    expect(controller.text, text);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Phone filters, reading details, keyboard resize and changing text',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      final db = await example();
      db.prefs.addAll({'lang': 'en', 'theme': 'oled'});
      db.note['body'] = 'She writes books. He likes books. It was written.';
      await tester.pumpWidget(Folio(db));
      await tester.pumpAndSettle();
      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await settleReview(tester);
      }

      await tap(find.textContaining('Flesch'));
      expect(find.text('Reading ease'), findsOneWidget);
      await tap(find.byTooltip('Close'));
      await tap(find.byTooltip('Word classes'));
      await tap(find.text('All classes'));
      await tap(find.text('Clear'));
      await tap(find.text('Verbs'));
      await tap(find.text('Apply'));
      expect(find.text('writes'), findsOneWidget);
      await tap(find.byTooltip('Potential Issues'));
      await tap(find.text('Clichés'));
      await tap(find.text('Passive Voice'));
      expect(find.text('was written'), findsOneWidget);
      await tap(find.byTooltip('Sentence length'));
      await tap(find.text('Long'));
      await tap(find.text('Same length'));
      expect(find.text('#1 · 3 words'), findsOneWidget);
      tester.view.viewInsets = const FakeViewPadding(bottom: 440);
      await tester.enterText(
        find.byKey(const ValueKey('body')),
        'A new start. It ends.',
      );
      await tester.pump(const Duration(seconds: 1));
      await settleReview(tester);
      expect(find.text('No matches.'), findsOneWidget);
      tester.view.resetViewInsets();
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Potential Issues isolate, cycle, switch and reset on a phone with Markdown hidden',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      final db = await example();
      db.prefs['showMarkdown'] = 'no';
      db.note['body'] =
          '🌳 **Era uma vez**. De repente! De repente. Muito, talvez.';
      await tester.pumpWidget(Folio(db));
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('body'));
      final c = tester.widget<TextField>(field).controller! as Manuscript;
      List<String> highlighted() => c
          .buildTextSpan(context: tester.element(field), withComposing: true)
          .children!
          .whereType<TextSpan>()
          .where((span) => span.style?.backgroundColor != null)
          .map((span) => span.text!)
          .toList();
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap(find.byTooltip('Possíveis problemas'));
      expect(highlighted(), ['Era uma vez', 'De repente', 'De repente']);
      await tap(find.text('de repente × 2'));
      expect(highlighted(), ['De repente', 'De repente']);
      expect(c.selection.start, c.text.indexOf('De repente'));
      await tap(find.text('de repente × 2'));
      expect(c.selection.start, c.text.lastIndexOf('De repente'));
      await tester.drag(find.text('de repente × 2'), const Offset(-125, 0));
      await tester.pumpAndSettle();
      await tap(find.text('era uma vez'));
      expect(highlighted(), ['Era uma vez']);
      await tap(find.byTooltip('Mostrar todas'));
      expect(highlighted(), hasLength(3));
      await tap(find.text('era uma vez'));
      await tap(find.text('Clichês'));
      await tap(find.text('Palavras de preenchimento'));
      expect(find.byTooltip('Mostrar todas'), findsNothing);
      expect(highlighted(), ['Muito', 'talvez']);
      await tap(find.text('muito'));
      expect(highlighted(), ['Muito']);
      await tester.enterText(field, 'Talvez seja verdade.');
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Mostrar todas'), findsNothing);
      expect(highlighted(), ['Talvez']);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'SVO starts-only preference works across tool changes and narrow layouts',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      final db = await example();
      db.prefs['lang'] = 'en';
      db.note['body'] = 'She reads books. Yesterday, she reads books.';
      await tester.pumpWidget(Folio(db));
      await tester.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.tap(f);
        await settleReview(tester);
      }

      await tap(find.byTooltip('Potential Issues'));
      await tap(find.text('Clichés'));
      await tap(find.text('SVO'));
      await tap(find.text('She · reads · books × 2'));
      expect(find.byTooltip('Show all'), findsOneWidget);
      await tap(find.byTooltip('Sentence openings only'));
      expect(db.prefs['svoStartOnly'], 'yes');
      expect(find.byTooltip('Show all'), findsNothing);
      expect(find.text('She · reads · books'), findsOneWidget);
      await tap(find.byTooltip('Repetitions'));
      await tap(find.byTooltip('Potential Issues'));
      expect(find.text('She · reads · books'), findsOneWidget);
      tester.view.physicalSize = const Size(1330, 800);
      await tester.pumpAndSettle();
      await tap(find.text('Sentence openings only'));
      expect(db.prefs['svoStartOnly'], 'no');
      expect(find.text('She · reads · books × 2'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
