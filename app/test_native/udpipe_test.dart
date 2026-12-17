// Integration tests require the real release shared library. See README.md.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:writer/library/library.dart';
import 'package:writer/main.dart';
import 'package:writer/review/review.dart';
import 'package:writer/review/udpipe.dart';

import '../test/widget_test.dart' show example;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final pt = Library(), en = Library()..prefs['lang'] = 'en';
  test(
    'Cancel a stale chapter and keep offsets correct for the next request',
    () async {
      final long = List.generate(
        220,
        (i) => 'Maria abriu a porta $i e encontrou o livro.',
      ).join('\n\n');
      var checks = 0;
      final cancelled = await parseWithUdpipe(
        long,
        true,
        isCurrent: () => ++checks == 1,
      );
      expect(cancelled, isEmpty);
      expect(checks, greaterThan(1));
      const current = '🌱 Maria abriu a porta.';
      final fresh = await parseWithUdpipe(current, true);
      final maria = fresh.single.firstWhere((w) => w.form == 'Maria');
      expect(maria.range.textInside(current), 'Maria');
    },
  );

  test('Long chapter checks preserve ranges across workers', () async {
    const sample = 'Era uma vez. **Nós** vai ao rio. João abriu o livro.';
    const count = 320;
    final chapter = List.filled(count, sample).join('\n\n');
    expect(chapter.length, greaterThanOrEqualTo(longNoteThreshold));
    for (final (tool, word) in [
      (0, 'vai'),
      (1, 'livro'),
      (2, 'rio'),
      (3, 'era uma vez'),
    ]) {
      final matches = await analyzeText(
        chapter,
        tool,
        0,
        pt,
        classes: WordClass.values.toSet(),
        onParserError: () => fail('No parser'),
      );
      final hit = matches.firstWhere((f) => f.word == word);
      expect(hit.ranges, hasLength(count), reason: word);
      expect(hit.ranges.last.textInside(chapter).toLowerCase(), word);
      if (tool == 0) expect(hit.suggestions, contains('vamos'));
    }
  });
  Future<List<Finding>> review(
    Library db,
    String text,
    int tool, {
    Issue? issue,
    LengthFilter? length,
  }) => analyzeText(
    text,
    tool,
    issue?.index ?? length?.index ?? 0,
    db,
    classes: WordClass.values.toSet(),
    onParserError: () => fail('Native UDPipe is required in this test'),
  );

  Future<List<String>> changes(Library db, String text) async {
    final syntax = await parseWithUdpipe(text, db.pt);
    return grammar(text, db.pt, syntax: syntax).map((f) {
      expect(f.ranges.single.textInside(text), f.word);
      return f.word + ' → ' + f.suggestions.single;
    }).toList();
  }

  test('Coordinated subjects in narration and dialogue', () async {
    expect(await changes(pt, '— Maria e João chegou tarde.'), [
      'chegou → chegaram',
    ]);
    expect(await changes(pt, 'Eu e você vai cedo.'), ['vai → vamos']);
    expect(
      await changes(
        pt,
        'Eu e você vamos embora. Ana ou Bia vai embora. A porta e a janela estão abertas.',
      ),
      isEmpty,
    );
    expect(await changes(en, 'Alice and Bob is here.'), ['is → are']);
    expect(await changes(en, 'My brother and I am ready.'), ['am → are']);
    expect(
      await changes(
        en,
        'She and I were happy. My sister or my brother is coming.',
      ),
      isEmpty,
    );
  });

  test('English inversion, bare infinitives and full contractions', () async {
    expect(
      await changes(
        en,
        'Did he write a book? Can she see us? Does he want to stay? Does the boy play football? I saw the dog run.',
      ),
      isEmpty,
    );
    expect(await changes(en, 'Do she write letters?'), ['Do → Does']);
    expect(await changes(en, 'Did she writes a letter?'), ['writes → write']);
    expect(await changes(en, "They doesn't know."), ["doesn't → don't"]);
    expect(await changes(en, "She don't know."), ["don't → doesn't"]);
    expect(
      await changes(
        en,
        'If I were you, I would run. She read a book yesterday.',
      ),
      isEmpty,
    );
  });

  test('Pronouns, participles and complete passive verb groups', () async {
    expect(await changes(pt, 'As cartas foram escrito.'), [
      'escrito → escritas',
    ]);
    final passive = await review(
      pt,
      'A carta tinha sido escrita por mim.',
      3,
      issue: Issue.passive,
    );
    expect(passive.single.word, 'tinha sido escrita');
    final english = await review(
      en,
      'She has been invited.',
      3,
      issue: Issue.passive,
    );
    expect(english.single.word, 'has been invited');
    expect(
      await review(en, 'It is raining. It was late.', 3, issue: Issue.loose),
      isEmpty,
    );
    const phrase = 'Ela a viu na escola. Eu canto todas as manhãs.';
    final tags = await review(pt, phrase, 2);
    expect(
      tags.where((f) => f.tone == WordClass.pronoun.index).map((f) => f.word),
      contains('a'),
    );
    expect(
      tags.where((f) => f.tone == WordClass.verb.index).map((f) => f.word),
      contains('canto'),
    );
  });

  test('Cached boundaries can be upgraded to tags and dependencies', () async {
    const src = 'The brown dog found a ball.';
    final simple = await parseWithUdpipe(src, false, level: UdLevel.boundaries);
    expect(simple.single.first.pos, isEmpty);
    final tags = await parseWithUdpipe(src, false, level: UdLevel.tags);
    expect(tags.single.where((w) => w.pos == 'NOUN'), hasLength(2));
    final full = await parseWithUdpipe(src, false);
    expect(full.single.singleWhere((w) => w.relation == 'obj').key, 'ball');
    expect(await parseWithUdpipe(src, false, isCurrent: () => false), isEmpty);
    final again = await parseWithUdpipe(src, false, level: UdLevel.tags);
    expect(again.single.singleWhere((w) => w.relation == 'obj').key, 'ball');
  });

  test('Markdown links, inline code and fenced blocks preserve editor offsets', () async {
    const text =
        '[Books](https://example.org/books) are here. \x60They is\x60\n\n'
        '\x60\x60\x60dart\nShe walk. Books books.\n\x60\x60\x60\n\n🌳 **They** is here.';
    expect(ReadingStats.fromText(text, false).wordCount, 6);
    final grammarHits = await review(en, text, 0);
    final correction = grammarHits.singleWhere((f) => f.note != null);
    expect(correction.ranges.single.start, text.lastIndexOf('is here.'));
    expect(correction.suggestions, ['are']);
    expect(
      grammarHits.any((f) => f.word == 'https' || f.word == 'dart'),
      isFalse,
    );
    final tags = await review(en, text, 2);
    expect(tags.where((f) => f.word == 'books').single.ranges.single.start, 1);
    expect((await review(en, text, 1)).any((f) => f.word == 'books'), isFalse);
    final lengths = await review(en, text, 4, length: LengthFilter.equal);
    expect(lengths.map((f) => f.label), ['#1 · 3 words', '#2 · 3 words']);
  });
  test('Portuguese model, syntax and exact Markdown ranges, including contractions', () async {
    const text =
        '🌳 **Maria** abriu a porta. A carta foi escrita por Ana.\n\nO canto da sala está escuro.';
    final doc = await parseWithUdpipe(text, true);
    expect(doc, hasLength(3));
    expect(doc.first.first.range.textInside(text), 'Maria');
    expect(doc.first.first.pos, 'PROPN');
    final door = doc.first.singleWhere((w) => w.relation == 'obj');
    expect(door.range.textInside(text), 'porta');
    expect(doc.first[door.head - 1].lemma, 'abrir');
    expect(
      doc.last.where((w) => w.range.textInside(text) == 'da').map((w) => w.pos),
      ['ADP', 'DET'],
    );
    final change = await parseWithUdpipe(
      'Hoje!\n\nO canto da sala está escuro.',
      true,
    );
    expect(change.last.first.range.start, 7);
  });
  test(
    'Classify homographs by context and preserve source selection',
    () async {
      const text = 'Eu **canto** de manhã. O canto da sala está escuro.';
      final tags = await review(pt, text, 2);
      final both = tags.where((f) => f.word == 'canto');
      expect(both.map((f) => f.tone), [
        WordClass.verb.index,
        WordClass.noun.index,
      ]);
      expect(both.first.ranges.single.start, text.indexOf('canto'));
      expect(both.last.ranges.single.start, text.lastIndexOf('canto'));
    },
  );
  test(
    'PT agreement crosses a prepositional phrase, including adjectives',
    () async {
      final wrong = await review(pt, 'As flores do jardim é bonita.', 0);
      expect(
        wrong.where((f) => f.note != null).expand((f) => f.suggestions),
        containsAll(['são', 'bonitas']),
      );
      final right = await review(pt, 'As flores do jardim são bonitas.', 0);
      expect(right.where((f) => f.note != null), isEmpty);
    },
  );
  test('Opt-in PT lemmas include the four original ranges', () async {
    const text =
        'Eu ando. Eles andam todo dia. Nós andamos pela vila. Gosto de andar.';
    final db = Library();
    expect(
      (await review(db, text, 1)).where((f) => f.word == 'andar'),
      isEmpty,
    );
    db.prefs['groupForms'] = 'yes';
    final lemma = (await review(
      db,
      text,
      1,
    )).singleWhere((f) => f.word == 'andar');
    expect(lemma.ranges.map((r) => r.textInside(text)), [
      'ando',
      'andam',
      'andamos',
      'andar',
    ]);
  });
  test(
    'EN tags, passive, SVO, pronouns, and sentence lengths use real syntax',
    () async {
      const text = 'She will book a train. I read a book.';
      final tags = await review(en, text, 2);
      expect(tags.where((f) => f.word == 'book').map((f) => f.tone), [
        WordClass.verb.index,
        WordClass.noun.index,
      ]);
      final passive = await review(
        en,
        'The door was carefully opened by her. He is tired.',
        3,
        issue: Issue.passive,
      );
      expect(passive.single.word, 'was carefully opened');
      const direct = '🌳 **She** reads books.';
      expect(
        (await review(en, direct, 3, issue: Issue.svo)).single.label,
        'She · reads · books',
      );
      expect(
        (await review(
          en,
          'This is important.',
          3,
          issue: Issue.loose,
        )).single.word,
        'this',
      );
      final shortest = await review(
        en,
        'It stopped. The dog ran away.',
        4,
        length: LengthFilter.shortest,
      );
      expect(shortest.single.word, 'It stopped.');
    },
  );
  test(
    'EN agreement uses the actual subject and preserves grammatical examples',
    () async {
      final wrong = await review(
        en,
        'The dogs near the house runs away. The dogs in the park is happy.',
        0,
      );
      expect(
        wrong.where((f) => f.note != null).expand((f) => f.suggestions),
        containsAll(['run', 'are']),
      );
      final right = await review(
        en,
        'The dogs near the house run away. The dogs in the park are happy.',
        0,
      );
      expect(right.where((f) => f.note != null), isEmpty);
    },
  );
  test(
    'Switch back to Portuguese, then handle blank and multi-paragraph text',
    () async {
      expect(
        (await review(
          pt,
          'A carta foi escrita por Ana.',
          3,
          issue: Issue.passive,
        )).single.word,
        'foi escrita',
      );
      expect(await parseWithUdpipe('  ', true), isEmpty);
      final repeated = List.filled(60, 'A menina leu o livro.').join('\n\n');
      final doc = await parseWithUdpipe(repeated, true);
      expect(doc.length, 60);
      expect(doc.last.first.range.start, repeated.lastIndexOf('A menina'));
    },
  );
  testWidgets(
    'Phone highlights real model results and grouping can be disabled',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      final db = await example();
      db.note['body'] = 'Eu ando. Eles andam. Nós andamos.';
      await tester.pumpWidget(Folio(db));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Repetições'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Agrupar flexões'));
      for (
        var i = 0;
        i < 200 && find.text('andar × 3').evaluate().isEmpty;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 20));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
      }
      expect(find.byTooltip('Revisão básica'), findsNothing);
      await tester.tap(find.text('andar × 3'));
      await tester.pumpAndSettle();
      final field = tester
          .widget<TextField>(find.byKey(const ValueKey('body')))
          .controller!;
      expect(field.selection.textInside(field.text), 'ando');
      await tester.tap(find.byTooltip('Agrupar flexões'));
      await tester.pumpAndSettle();
      expect(find.text('andar × 3'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
