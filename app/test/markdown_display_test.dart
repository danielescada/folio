import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:writer/main.dart';
import 'package:writer/editor/manuscript.dart';
import 'package:writer/review/review.dart';

import 'widget_test.dart' show example;

void main() {
  testWidgets('Visibility is local and persistent, including across notes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1180, 800);
    tester.view.devicePixelRatio = 1;
    final db = await example();
    const source = '🌳 **Clara** e *Ana*.';
    db.note['body'] = source;
    await tester.pumpWidget(Folio(db));
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('body'));
    Manuscript controller() =>
        tester.widget<TextField>(field).controller as Manuscript;
    final c = controller();
    final start = source.indexOf('Clara');
    c.selection = TextSelection(baseOffset: start, extentOffset: start + 5);
    c.highlight([
      Finding('clara')..ranges.add(TextRange(start: start, end: start + 5)),
    ], false);
    Future<void> tap(Finder f) async {
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    expect(c.showMarkdown, isTrue);
    await tap(find.text('Configurações'));
    await tap(find.text('Mostrar Markdown'));
    expect(db.prefs['showMarkdown'], 'no');
    expect(c.showMarkdown, isFalse);
    await tap(find.byTooltip('Fechar'));
    expect(c.selection.textInside(c.text), 'Clara');
    expect(c.text, '🌳 Clara e Ana.');
    expect(c.markdown, source);
    expect(db.note['body'], source);
    final span = c.buildTextSpan(
      context: tester.element(field),
      withComposing: true,
    );
    expect(span.toPlainText(includeSemanticsLabels: false), c.text);
    expect(span.toPlainText(), '🌳 Clara e Ana.');
    final bold = span.children!.whereType<TextSpan>().singleWhere(
      (s) => s.text == 'Clara',
    );
    expect(bold.style!.fontWeight, FontWeight.bold);
    expect(bold.style!.backgroundColor, isNotNull);
    await tap(find.text('Nova nota'));
    expect(controller().showMarkdown, isFalse);
    await tap(find.text('Configurações'));
    await tap(find.text('English'));
    await tap(find.text('Show Markdown'));
    expect(controller().showMarkdown, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Hidden markers occupy neither layout width nor editing positions',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: Text('test'))),
      );
      final context = tester.element(find.text('test'));
      final c = Manuscript('**texto**')..showMarkdown = false;
      addTearDown(c.dispose);
      const style = TextStyle(fontSize: 20);
      TextSpan render() =>
          c.buildTextSpan(context: context, style: style, withComposing: true);
      double width(TextSpan span) {
        final painter = TextPainter(
          text: span,
          textDirection: TextDirection.ltr,
        )..layout();
        final result = painter.width;
        painter.dispose();
        return result;
      }

      expect(
        width(render()),
        closeTo(
          width(
            const TextSpan(
              text: 'texto',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          .1,
        ),
      );
      const manuscript =
          '# Um **título**\n> Uma *fala*.\n[Nome](https://site.com)\n~~Fim~~';
      c.text = manuscript;
      expect(render().toPlainText(), 'Um título\nUma fala.\nNome\nFim');
      expect(render().toPlainText(includeSemanticsLabels: false), c.text);
      c.showMarkdown = true;
      expect(c.text, manuscript);
      expect(render().toPlainText(), c.text);
      c.showMarkdown = false;
      c.text = '2 * 3 e 2 < 4. **incompleto';
      expect(render().toPlainText(), c.text);
    },
  );
}
