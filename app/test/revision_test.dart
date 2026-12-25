import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:writer/editor/manuscript.dart';
import 'package:writer/main.dart';
import 'package:writer/review/review.dart';
import 'widget_test.dart' show example;

void main() {
  test(
    'Nearby pairs count common words and include each occurrence once',
    () async {
      final db = await example();
      const chapter = 'Café café café.\n\nCafé sozinho.';
      Future<List<Finding>> repeat(String text, String scope) {
        db.prefs['repeatScope'] = scope;
        return analyzeText(text, 1, 0, db);
      }

      expect((await repeat(chapter, 'chapter')).single.ranges, hasLength(4));
      expect((await repeat(chapter, 'paragraph')).single.ranges, hasLength(3));
      final spaced = 'Ilha ' + 'de ' * 49 + 'ilha ' + 'de ' * 50 + 'ilha';
      expect((await repeat(spaced, '50')).single.ranges, hasLength(2));
      expect((await repeat(spaced, '100')).single.ranges, hasLength(3));
      expect((await repeat('Café\n\ncafé', 'paragraph')), isEmpty);
    },
  );
  test(
    'Portuguese and English optional checks skip literal code and ordinary speech',
    () async {
      final db = await example();
      for (final (pt, filter, extra, plain, openings) in [
        (
          true,
          'notou que',
          'subiu para cima',
          '— Eu vi o mar.\n— Eu vi a serra.\n— Eu vi o cais.',
          'Ela ouviu. Ela saiu. Ela sorriu.',
        ),
        (
          false,
          'realised that',
          'end result',
          '“I see.”\n“I know.”\n“I understand.”',
          'She left. She came back. She slept.',
        ),
      ]) {
        Future<List<Finding>> check(String text, Issue issue) =>
            analyzeText(text, 3, issue.index, db, portuguese: pt);
        expect(
          (await check(
            '🌅 **$filter**',
            Issue.filter,
          )).single.ranges.single.start,
          5,
        );
        expect((await check(extra, Issue.redundancy)).single.word, extra);
        expect(
          (await check(openings, Issue.openings)).single.ranges,
          hasLength(3),
        );
        for (final issue in [Issue.filter, Issue.redundancy, Issue.openings]) {
          expect(await check(plain, issue), isEmpty);
          expect(await check('`$extra $filter $openings`', issue), isEmpty);
        }
        expect(
          await check(openings.split('.').take(2).join('.'), Issue.openings),
          isEmpty,
        );
      }
    },
  );
  test(
    'Paragraph checks retain the source offsets and ignore soft wraps',
    () async {
      final db = await example();
      final source =
          'Um\ndois.\n\nTrês quatro.\n\nCinco seis.\n\n' + 'palavra ' * 120;
      Future<List<Finding>> find(LengthFilter filter) =>
          analyzeText(source, 4, filter.index, db);
      expect(
        (await find(
          LengthFilter.longParagraph,
        )).single.ranges.first.textInside(source).trim(),
        ('palavra ' * 120).trim(),
      );
      expect(await find(LengthFilter.shortParagraph), hasLength(3));
      expect(await find(LengthFilter.paragraphRhythm), hasLength(3));
    },
  );
  testWidgets(
    'Word target counts active chapters and book review jumps to prose',
    (tester) async {
      tester.view.physicalSize = const Size(1230, 960);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = await example();
      db.prefs['lang'] = 'en';
      for (final chapter in db.notes(db.book['id']).toList())
        chapter['body'] = '';
      final first = db.notes(db.book['id']).first;
      first['body'] = 'First **winter** and winter.';
      db.note['body'] = 'One day.';
      final archived = db.notes(db.book['id']).last;
      archived['body'] = 'winter winter';
      db.change(archived, 'archived', true);
      await tester.pumpWidget(Folio(db));
      await tester.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap(find.byTooltip('Word count'));
      expect(find.text('6 words'), findsOneWidget);
      await tap(find.text('Book word target'));
      await tester.enterText(find.byType(TextFormField), '12');
      await tap(find.text('Save').last);
      expect(find.textContaining('50%'), findsOneWidget);
      await tap(find.byTooltip('Close').last);
      await tap(find.byTooltip('Book options').first);
      await tap(find.text('Review book'));
      await tap(find.text('Repetitions').last);
      expect(find.text('Prólogo'), findsNWidgets(2));
      await tap(find.text('Prólogo').last);
      await tap(find.text('winter').first);
      expect(db.selected, first['id']);
      final doc =
          tester
                  .widget<TextField>(find.byKey(const ValueKey('body')))
                  .controller
              as Manuscript;
      expect(doc.selection.textInside(doc.text), 'winter');
      await tester.pumpWidget(const SizedBox());
    },
  );
}
