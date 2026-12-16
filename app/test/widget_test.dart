import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:writer/main.dart';
import 'package:writer/library/library.dart';
import 'package:writer/editor/manuscript.dart';
import 'package:writer/review/review.dart';

Future<Library> example() async {
  final db = Library(
    (route, args) async => switch (route) {
      'load' => {'items': [], 'version': ''},
      'save' => {'version': 'test'},
      _ => true,
    },
  );
  await db.load();
  return db;
}

void main() {
  test('Markdown preserves accents and selection', () {
    final c = Manuscript('No coração');
    c.selection = const TextSelection(baseOffset: 3, extentOffset: 10);
    c.surround('**');
    expect(c.text, 'No **coração**');
    c.surround('**');
    expect(c.text, 'No coração');
    c.prefix('> ');
    expect(c.text, '> No coração');
  });
  test('Portuguese review', () async {
    final db = await example();
    expect(
      (await analyzeText('Era uma vez uma casa. Casa!', 1, 0, db)).single.word,
      'casa',
    );
    expect((await analyzeText('Era uma vez', 3, 0, db)).length, 1);
  });
  for (final size in const [
    Size(1350, 860),
    Size(840, 630),
    Size(390, 810),
    Size(360, 340),
    Size(670, 250),
  ]) {
    testWidgets('writing at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      final db = await example();
      await tester.pumpWidget(Folio(db));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNWidgets(2));
      final field = find.byKey(const ValueKey('body'));
      await tester.enterText(field, 'Era uma vez um coração.');
      await tester.pump(const Duration(seconds: 1));
      expect(db.note['body'], 'Era uma vez um coração.');
      expect(db.dirty, isFalse);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
