import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:writer/editor/manuscript.dart';
import 'package:writer/library/library.dart';
import 'package:writer/main.dart';

import 'widget_test.dart' show example;

void main() {
  final field = find.byKey(const ValueKey('body'));
  final title = find.byKey(const ValueKey('title'));
  Manuscript editor(WidgetTester tester) =>
      tester.widget<TextField>(field).controller as Manuscript;
  Future<void> mount(
    WidgetTester tester,
    Library db, {
    Size size = const Size(1160, 740),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetViewInsets);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(Folio(db));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<void> ctrl(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(key);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  testWidgets('Touch targets and editor labels on tablets and phones', (
    t,
  ) async {
    await mount(t, await example(), size: const Size(1100, 790));
    for (final size in [const Size(1100, 790), const Size(360, 720)]) {
      t.view.physicalSize = size;
      await t.pumpAndSettle();
      expect(t.getSemantics(field).label, contains('Texto da nota'));
      expect(t.getSemantics(title).label, contains('Título da nota'));
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    }
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
    'A distant review result scrolls into view without opening the keyboard',
    (t) async {
      final db = await example();
      db.note['body'] = 'Clara leu o livro.\n\n' * 35 + 'Era uma vez.';
      await mount(t, db, size: const Size(360, 690));
      await tap(t, find.byTooltip('Possíveis problemas'));
      await tap(t, find.text('era uma vez'));
      expect(editor(t).selection.textInside(editor(t).text), 'Era uma vez');
      expect(t.testTextInput.isVisible, isFalse);
      expect(t.getTopLeft(title).dy, lessThan(0));
      await t.showKeyboard(field);
      t.view.viewInsets = const FakeViewPadding(bottom: 355);
      await t.pumpAndSettle();
      final page = find
          .ancestor(of: field, matching: find.byType(SingleChildScrollView))
          .first;
      expect(t.getSize(page).height, greaterThan(155));
      expect(find.byTooltip('Mostrar todas'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Hundreds of chapters stay lazy while the count follows edits', (
    t,
  ) async {
    final db = await example();
    for (var i = 0; i < 500; i++) {
      db.add('Parte $i', db.book['id'], 'Texto.');
    }
    await db.save();
    await mount(t, db);
    expect(find.textContaining('Parte ').evaluate().length, lessThan(25));
    await t.enterText(field, 'Palavra');
    await t.pump();
    expect(find.text('1 palavra'), findsOneWidget);
    await t.enterText(field, 'Só duas.');
    await t.pump();
    expect(find.text('2 palavras'), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
    expect(db.note['body'], 'Só duas.');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Switching chapters restores scroll and selects only the same revision',
    (t) async {
      final db = await example();
      final original = db.note;
      final label = original['title'];
      const text = 'As **folhas** caem.\n\n';
      original['body'] = text * 80;
      db.prefs['showMarkdown'] = 'no';
      await mount(t, db);
      final manuscript = editor(t);
      manuscript.selection = const TextSelection(
        baseOffset: 3,
        extentOffset: 9,
      );
      final page = find
          .ancestor(of: field, matching: find.byType(SingleChildScrollView))
          .first;
      await t.drag(page, const Offset(0, -400));
      await t.pumpAndSettle();
      final top = t.getTopLeft(title).dy;
      expect(top, lessThan(0));
      await tap(t, find.text('Prólogo'));
      await tap(t, find.text('Configurações'));
      await tap(t, find.text('Mostrar Markdown'));
      await tap(t, find.byTooltip('Fechar'));
      await tap(t, find.text(label));
      expect(t.getTopLeft(title).dy, closeTo(top, 1));
      expect(editor(t).selection.textInside(editor(t).text), 'folhas');
      final current = editor(t);
      await tap(t, find.text(label).first);
      expect(editor(t), same(current));
      await tap(t, find.text('Prólogo'));
      db.change(original, 'body', 'Outro texto, com novas posições.');
      await tap(t, find.text(label));
      expect(editor(t).selection.isCollapsed, isTrue);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Compact library scrolls to Settings above a landscape keyboard',
    (t) async {
      final db = await example();
      await mount(t, db, size: const Size(900, 580));
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      t.view.viewInsets = const FakeViewPadding(bottom: 400);
      await t.pumpAndSettle();
      final sidebar = find
          .descendant(
            of: find.byType(ListView).first,
            matching: find.byType(Scrollable),
          )
          .first;
      await t.scrollUntilVisible(
        find.text('Configurações'),
        120,
        scrollable: sidebar,
      );
      await tap(t, find.text('Configurações'));
      expect(find.byType(AlertDialog), findsOneWidget);
      final options = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(SingleChildScrollView),
      );
      expect(t.getSize(options.first).height, greaterThanOrEqualTo(48));
      await t.ensureVisible(find.text('Atalhos'));
      await t.pumpAndSettle();
      await tap(t, find.text('Atalhos'));
      expect(find.text('Ctrl+Shift+Z'), findsOneWidget);
      await tap(t, find.byTooltip('Fechar').hitTestable());
      expect(find.text('Ctrl+Shift+Z'), findsNothing);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'The book name survives a landscape keyboard opening and closing',
    (t) async {
      final db = await example();
      await mount(t, db, size: const Size(900, 555));
      await tap(t, find.byTooltip('Novo livro'));
      final input = find.byType(TextFormField);
      const name = 'As ilhas de agosto';
      await t.enterText(input, name);
      for (final keyboard in [420.0, 0.0, 420.0]) {
        t.view.viewInsets = FakeViewPadding(bottom: keyboard);
        await t.pumpAndSettle();
        expect(find.text(name), findsOneWidget);
        expect(find.text('Confirmar').hitTestable(), findsOneWidget);
      }
      await tap(t, find.text('Confirmar'));
      expect(db.book['title'], name);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Title shortcuts do not modify the manuscript and Ctrl+K keeps the selected word',
    (t) async {
      final db = await example();
      db.note['body'] = 'O rio.';
      db.prefs['showMarkdown'] = 'no';
      await mount(t, db);
      await t.showKeyboard(title);
      await ctrl(t, LogicalKeyboardKey.keyB);
      expect(editor(t).active('**'), isFalse);
      expect(db.note['body'], 'O rio.');
      await t.showKeyboard(field);
      editor(t).selection = const TextSelection(baseOffset: 2, extentOffset: 5);
      await ctrl(t, LogicalKeyboardKey.keyK);
      await t.enterText(find.byType(TextFormField), 'https://example.org/rio');
      await tap(t, find.text('Confirmar'));
      expect(db.note['body'], 'O [rio](https://example.org/rio).');
      await t.showKeyboard(field);
      await ctrl(t, LogicalKeyboardKey.keyZ);
      expect(db.note['body'], 'O rio.');
      await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await ctrl(t, LogicalKeyboardKey.keyZ);
      await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      expect(db.note['body'], 'O [rio](https://example.org/rio).');
      await ctrl(t, LogicalKeyboardKey.comma);
      expect(find.text('Fonte do editor'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Failed autosave leaves the text editable and retries the latest revision',
    (t) async {
      final source = await example();
      var failWrite = true;
      String? saved;
      final db = Library((op, args) async {
        if (op == 'load')
          return {
            'version': 'initial',
            'items': source.items,
            'preferences': {'note': source.selected},
          };
        if (op == 'save') {
          if (failWrite) throw const FileSystemException('No space');
          saved = (args['items'] as List).singleWhere(
            (e) => e['id'] == source.selected,
          )['body'];
          return {'version': 'saved'};
        }
        return true;
      });
      await db.load();
      await mount(t, db);
      await t.enterText(field, 'Primeiro rascunho');
      await t.pump(const Duration(seconds: 1));
      await t.pumpAndSettle();
      expect(db.dirty, isTrue);
      expect(find.byTooltip('Tentar salvar'), findsOneWidget);
      await t.enterText(field, 'Segunda versão');
      failWrite = false;
      await tap(t, find.byTooltip('Tentar salvar'));
      expect(saved, 'Segunda versão');
      expect(db.dirty, isFalse);
      expect(find.byTooltip('Tentar salvar'), findsNothing);
      await t.pumpWidget(const SizedBox());
    },
  );
}
