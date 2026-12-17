import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:writer/editor/manuscript.dart';
import 'package:writer/library/library.dart';
import 'package:writer/library/storage.dart';
import 'package:writer/main.dart';

import 'widget_test.dart' show example;

void main() {
  final picker = find.byType(DropdownButtonFormField<String>);
  final title = find.byKey(const ValueKey('title'));
  final body = find.byKey(const ValueKey('body'));

  testWidgets('Font previews change only the manuscript and keep selection', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1120, 740);
    tester.view.devicePixelRatio = 1;
    final db = await example();
    db.prefs['showMarkdown'] = 'no';
    db.note['body'] = '**Água** e *açúcar*.';
    final source = db.markdown(db.note);
    final revision = db.note['rev'];
    await tester.pumpWidget(Folio(db));
    await tester.pumpAndSettle();
    final controller = tester.widget<TextField>(body).controller as Manuscript;
    const selection = TextSelection(baseOffset: 0, extentOffset: 4);
    controller.selection = selection;
    Future<void> tap(Finder target) async {
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    void checkFont(String family) {
      for (final field in [title, body]) {
        expect(tester.widget<TextField>(field).style!.fontFamily, family);
      }
      expect(
        Theme.of(tester.element(body)).textTheme.bodyMedium!.fontFamily,
        'SourceSans',
      );
      expect(
        tester.widget<Text>(find.text('Fólio')).style!.fontFamily,
        'SourceSerif',
      );
    }

    checkFont('SourceSerif');
    await tap(find.text('Configurações'));
    expect(find.text('Fonte do editor'), findsOneWidget);
    const options = {
      'Atkinson Hyperlegible Next': 'AtkinsonHyperlegibleNext',
      'EB Garamond': 'EBGaramond',
      'IBM Plex Mono': 'IBMPlexMono',
      'Literata': 'Literata',
      'Source Sans 3': 'SourceSans3',
      'Source Serif 4 (padrão)': 'SourceSerif',
    };
    for (final option in options.entries) {
      await tap(picker);
      final choice = find.text(option.key).last;
      expect(tester.widget<Text>(choice).style!.fontFamily, option.value);
      await tap(choice);
      expect(db.prefs['editorFont'], option.value);
      checkFont(option.value);
    }
    await tap(find.byTooltip('Fechar'));
    expect(tester.widget<TextField>(body).controller, same(controller));
    expect(controller.selection, selection);
    expect(controller.text, 'Água e açúcar.');
    expect(db.markdown(db.note), source);
    expect(db.note['rev'], revision);
    expect(db.dirty, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Phone handles an unknown preference and English labels', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    final db = await example();
    db.prefs['editorFont'] = 'missing';
    await tester.pumpWidget(Folio(db));
    await tester.pumpAndSettle();
    Future<void> tap(Finder target) async {
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    expect(tester.widget<TextField>(body).style!.fontFamily, 'SourceSerif');
    await tap(find.byTooltip('Biblioteca'));
    await tap(find.text('Configurações'));
    await tap(find.text('English'));
    await tap(find.text('OLED'));
    expect(find.text('Editor Font'), findsOneWidget);
    expect(find.text('Source Serif 4 (Default)'), findsOneWidget);
    await tap(picker);
    await tap(find.text('Atkinson Hyperlegible Next').last);
    await tap(find.byTooltip('Close'));
    expect(
      tester.widget<TextField>(body).style!.fontFamily,
      'AtkinsonHyperlegibleNext',
    );
    await tester.pumpWidget(const SizedBox());
  });

  test(
    'Font persists locally without changing sync data or Markdown',
    () async {
      final home = Directory.systemTemp.createTempSync('folio-font-');
      addTearDown(() => home.deleteSync(recursive: true));
      final store = LocalStore(home);
      final db = Library(store.call);
      await db.load();
      final before = await store.call('cloudState', {});
      final file = File('${home.path}/Markdown/example-0/example-2.md');
      final text = file.readAsStringSync();
      await db.prefer('editorFont', 'Literata');
      final reopened = Library(LocalStore(home).call);
      await reopened.load();
      expect(reopened.prefs['editorFont'], 'Literata');
      expect(await store.call('cloudState', {}), before);
      expect(file.readAsStringSync(), text);
    },
  );
}
