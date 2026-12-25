import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:writer/editor/manuscript.dart';
import 'package:writer/main.dart';
import 'widget_test.dart' show example;

void main() {
  void type(Manuscript m, String text, {bool composing = false}) {
    final start = m.selection.start;
    m.value = TextEditingValue(
      text: m.text.replaceRange(start, start, text),
      selection: TextSelection.collapsed(offset: start + text.length),
      composing: composing
          ? TextRange(start: start, end: start + text.length)
          : TextRange.empty,
    );
  }

  Manuscript at(String s, {bool visible = true}) => Manuscript(s)
    ..showMarkdown = visible
    ..smartPunctuation = true
    ..selection = TextSelection.collapsed(offset: s.length);
  for (final raw in [false, true]) {
    test('Curly punctuation and immediate undo, source visible $raw', () {
      final m = at('', visible: raw);
      for (final c in '"I\'m here"'.split('')) type(m, c);
      expect(m.markdown, '“I’m here”');
      m.undo();
      expect(m.markdown, '“I’m here"');
      m.redo();
      expect(m.markdown, '“I’m here”');
      type(m, '-');
      type(m, '-');
      expect(m.markdown, '“I’m here”—');
      m.undo();
      expect(m.markdown, '“I’m here”--');
      final line = at('--', visible: raw)..portuguese = true;
      type(line, ' ');
      expect(line.markdown, '— ');
      final block = at('~~~\n', visible: true);
      type(block, '"');
      expect(block.markdown, '~~~\n"');
      final paste = at('', visible: raw);
      type(paste, '"A"--B');
      expect(paste.markdown, '"A"--B');
      final input = at('', visible: raw);
      type(input, '"', composing: true);
      expect(input.markdown, '"');
    });
  }
  test('Focus range follows the caret in the current paragraph', () {
    final m = at('A. B. C.\nOlá! Bom dia. E agora?')
      ..focusMode = FocusScopeMode.sentence;
    expect(m.focusRange.textInside(m.text), 'E agora?');
    m.selection = const TextSelection.collapsed(offset: 17);
    expect(m.focusRange.textInside(m.text).trim(), 'Bom dia.');
    m.focusMode = FocusScopeMode.paragraph;
    expect(m.focusRange.textInside(m.text), 'Olá! Bom dia. E agora?');
    m.focusMode = FocusScopeMode.full;
    expect(m.focusRange.isValid, isFalse);
  });
  final field = find.byKey(const ValueKey('body'));
  testWidgets(
    'Local position restores hidden Markdown and rejects a different revision',
    (tester) async {
      final db = await example();
      db.prefs['showMarkdown'] = 'no';
      db.note['body'] = '**Café** e lua.\n' * 80;
      Future<void> mount() async {
        await tester.pumpWidget(Folio(db));
        await tester.pumpAndSettle();
      }

      Manuscript body() =>
          tester.widget<TextField>(field).controller as Manuscript;
      ScrollController scroll() => tester
          .widget<SingleChildScrollView>(
            find
                .ancestor(
                  of: field,
                  matching: find.byType(SingleChildScrollView),
                )
                .first,
          )
          .controller!;
      await mount();
      body().selection = const TextSelection.collapsed(offset: 5);
      scroll().jumpTo(250);
      await tester.pump(const Duration(seconds: 1));
      expect(db.prefs['position-' + db.selected], isNotNull);
      await tester.pumpWidget(const SizedBox());
      await mount();
      expect(body().selection.extentOffset, 5);
      expect(scroll().offset, closeTo(250, 1));
      await tester.pumpWidget(const SizedBox());
      db.note['rev'] = 'other';
      await mount();
      expect(body().selection.extentOffset, isNot(5));
      expect(scroll().offset, 0);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('Typewriter follows typing and lets the writer scroll away', (
    tester,
  ) async {
    final db = await example();
    db.prefs['typewriter'] = 'yes';
    db.note['body'] = 'First.\n' * 60;
    await tester.pumpWidget(Folio(db));
    await tester.pumpAndSettle();
    await tester.showKeyboard(field);
    final body = tester.widget<TextField>(field).controller as Manuscript;
    body.selection = TextSelection.collapsed(offset: body.text.length);
    type(body, 'x');
    await tester.pumpAndSettle();
    final scroll = tester
        .widget<SingleChildScrollView>(
          find
              .ancestor(of: field, matching: find.byType(SingleChildScrollView))
              .first,
        )
        .controller!;
    expect(scroll.position.pixels, greaterThan(500));
    scroll.jumpTo(0);
    await tester.pumpAndSettle();
    expect(scroll.offset, 0);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
    'Jump to a chapter from the library and change writing preferences',
    (tester) async {
      tester.view.physicalSize = const Size(1160, 980);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = await example();
      db.prefs['lang'] = 'en';
      await tester.pumpWidget(Folio(db));
      await tester.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap(find.byTooltip('Go to chapter'));
      await tester.enterText(find.byType(TextField).last, 'pró');
      await tester.pumpAndSettle();
      await tap(find.text('Prólogo').last);
      expect(db.note['title'], 'Prólogo');
      await tap(find.text('Settings'));
      await tap(find.text('Writing'));
      await tap(find.text('Sentence'));
      await tap(find.text('Smart punctuation'));
      expect(db.prefs['focus'], 'sentence');
      expect(db.prefs['smartPunctuation'], 'yes');
      await tester.pumpWidget(const SizedBox());
    },
  );
}
