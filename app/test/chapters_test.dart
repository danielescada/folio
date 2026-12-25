import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:writer/library/library.dart';
import 'package:writer/library/records.dart';
import 'package:writer/editor/manuscript.dart';
import 'package:writer/main.dart';
import 'widget_test.dart' show example;

void main() {
  test(
    'Book fields converge independently across old and concurrent libraries',
    () async {
      final a = await example(), b = await example();
      final original = checkedRows(jsonDecode(jsonEncode(a.items)));
      final id = a.book['id'];
      List<String> order(Library l) =>
          l.notes(id).map((r) => r['id'] as String).toList();
      final ids = order(a);
      a.moveChapter(a.book, 1, 0);
      a.setLanguage(a.book, 'en');
      expect(a.pt, isTrue);
      expect(a.reviewPt, isFalse);
      b.change(b.note, 'body', 'Versão offline');
      b.change(b.book, 'title', 'Revisado');
      a.items = mergeRows(a.items, b.items);
      expect(a.book['title'], 'Revisado');
      expect(a.note['body'], 'Versão offline');
      expect(order(a).first, ids[1]);
      b.items = mergeRows(b.items, a.items);
      a.moveChapter(a.book, 0, 2);
      b.moveChapter(b.book, 0, 3);
      b.setLanguage(b.book, 'pt');
      final right = mergeRows(b.items, a.items);
      a.items = mergeRows(a.items, b.items);
      b.items = mergeRows(right, original);
      expect(order(a), order(b));
      expect(a.language(a.book), 'pt');
      expect(order(a), unorderedEquals(ids));
      expect(a.books.length, 2);
      a.change(a.note, 'archived', true);
      expect(order(a), isNot(contains(a.selected)));
      expect(
        () => checkedRows([
          {...a.book, 'chapterOrder': {}},
        ]),
        throwsFormatException,
      );
    },
  );
  test('Find works across markup, preserves links and ignores code', () {
    const raw =
        '🌙 **Café** [café](https://café.io) \n- ca*fé* caféine `café`\n~~~\ncafé\n~~~';
    final result = searchProse(raw, 'café', whole: true, replacement: 'rio');
    expect(result.count, 3);
    expect(result.hits.first.range.textInside(raw), 'Café');
    expect(
      result.updated,
      '🌙 **rio** [rio](https://café.io) \n- rio caféine `café`\n~~~\ncafé\n~~~',
    );
    expect(searchProse(raw, 'Café', exact: true).count, 1);
    expect(searchProse(raw, 'https').count, 0);
    expect(
      searchProse(raw, 'Café café', whole: true, replacement: 'test').updated,
      isNull,
    );
  });
  test(
    'A later page preserves exact positions including a supplementary character',
    () {
      final sample = '✨ terra ' * 240;
      final page = searchProse(sample, 'terra', offset: 200);
      expect(page.hits.length, 40);
      expect(page.count, 240);
      final last = page.hits.last;
      expect(last.index, 239);
      expect(last.emphasis.textInside(last.excerpt), 'terra');
      expect(last.range.start, sample.lastIndexOf('terra'));
      final updated = searchProse(
        sample,
        'terra',
        replacement: 'lua',
        only: last.index,
      ).updated!;
      expect(updated, endsWith('✨ terra ✨ lua '));
    },
  );
  test('Bulk edit is atomic if a chapter changed', () async {
    final db = await example();
    final edits = {
      for (final row in db.notes(db.book['id']))
        row['id'] as String: (before: row['body'] as String, after: 'Edited'),
    };
    db.change(db.note, 'body', 'Late');
    expect(() => db.replaceBodies(edits), throwsStateError);
    expect(db.items.any((e) => e['body'] == 'Edited'), isFalse);
  });
  testWidgets('Replace previews all matches and undoes them as one edit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1180, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = await example();
    db.prefs['lang'] = 'en';
    db.change(db.note, 'body', '**Apple** apple');
    await tester.pumpWidget(Folio(db));
    await tester.pumpAndSettle();
    Future<void> tap(Finder target) async {
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap(find.byTooltip('Note options'));
    await tap(find.text('Find and replace'));
    await tester.enterText(find.byType(TextFormField).first, 'apple');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    await tap(find.byTooltip('Replace'));
    await tester.enterText(find.byType(TextFormField).last, 'pear');
    await tap(find.text('Replace all'));
    expect(db.note['body'], '**Apple** apple');
    await tap(find.text('Replace all').last);
    expect(db.note['body'], '**pear** pear');
    await tap(find.text('Undo').last);
    expect(db.note['body'], '**Apple** apple');
    await tester.pumpWidget(const SizedBox());
  });
}
