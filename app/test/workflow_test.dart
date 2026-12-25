import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:writer/library/library.dart';
import 'package:writer/main.dart';
import 'package:writer/library/storage.dart';
import 'package:writer/review/review.dart';
import 'package:writer/sync/wire.dart';

import 'widget_test.dart' show example;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final pt in [true, false]) {
    testWidgets('Folder errors hide manuscript excerpts (pt $pt)', (t) async {
      t.view.physicalSize = const Size(1150, 740);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final source = await example();
      const privateText = 'Private passage #423';
      final db = Library((op, args) async {
        if (op == 'load') {
          return {
            'version': 'saved',
            'items': source.items,
            'preferences': {
              'note': source.selected,
              'lang': pt ? 'pt' : 'en',
              'Dropbox': '/test',
            },
          };
        }
        if (op == 'folder') {
          throw const FormatException('Bad JSON', privateText, 0);
        }
        fail('Unexpected operation $op');
      });
      await db.load();
      await t.pumpWidget(Folio(db));
      await t.pumpAndSettle();
      for (final label in [
        pt ? 'Sincronizar' : 'Sync',
        'Dropbox',
        pt ? 'Usar pasta anterior' : 'Use previous folder',
        pt ? 'Confirmar e sincronizar' : 'Confirm and sync',
      ]) {
        await t.tap(find.text(label));
        await t.pumpAndSettle();
      }
      expect(find.textContaining(privateText), findsNothing);
      expect(find.textContaining('Bad JSON'), findsNothing);
      expect(
        find.textContaining(pt ? 'Cópia inválida' : 'Invalid copy'),
        findsOneWidget,
      );
      expect(db.version, 'saved');
      expect(db.note['body'], source.note['body']);
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('Cancelling the Bluetooth wait returns to the same manuscript', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1150, 740);
    tester.view.devicePixelRatio = 1;
    final source = await example();
    final db = Library((op, args) async {
      if (op == 'load')
        return {
          'version': 'saved',
          'items': source.items,
          'preferences': {'note': source.selected},
        };
      if (op == 'paired') return {'peer': 'Tablet'};
      if (op == 'bluetooth') {
        final wait = args['wait'] as PeerWait;
        await wait.cancelled;
        wait.check();
      }
      fail('Unexpected operation $op');
    });
    await db.load();
    await tester.pumpWidget(Folio(db));
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('body'));
    final controller = tester.widget<TextField>(field).controller;
    for (final option in ['Sincronizar', 'Bluetooth', 'Tablet · peer']) {
      await tester.tap(find.text(option));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Receber'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Aguardando o computador…'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Espera cancelada.'), findsOneWidget);
    expect(tester.widget<TextField>(field).controller, same(controller));
    expect(db.version, 'saved');
    await tester.pumpWidget(const SizedBox());
  });
  test('Read and update existing v0.3 data; folder sync round trip', () async {
    final temp = await Directory.systemTemp.createTemp('folio-test');
    addTearDown(() => temp.delete(recursive: true));
    Future<dynamic> api(String device, String method, Entry args) =>
        LocalStore(Directory(temp.path + "/$device")).call(method, args);

    await api('one', 'save', {
      'version': '',
      'items': [
        {
          'id': 'b',
          'rev': 'b0',
          'book': 'root',
          'title': 'Livro antigo',
          'body': '',
          'past': [],
        },
        {
          'id': 'n',
          'rev': 'rev0',
          'book': 'b',
          'title': 'Cena',
          'body': 'Uma ação.',
          'past': [],
        },
      ],
    });
    await api('one', 'preference', {'key': 'theme', 'value': 'oled'});
    final a = Library((m, d) => api('one', m, d));
    final b = Library((m, d) => api('two', m, d));
    await a.load();
    expect(a.theme, 'oled');
    expect(a.note['body'], 'Uma ação.');
    await a.sync('folder', {'folder': temp.path});
    await b.load();
    await b.sync('folder', {'folder': temp.path});
    a.change(a.note, 'body', 'Escrito no Linux.');
    b.change(
      b.items.firstWhere((n) => n['id'] == 'n'),
      'body',
      'Texto do tablet.',
    );
    for (final lib in [b, a, b]) {
      await lib.sync('folder', {'folder': temp.path});
    }
    for (final lib in [a, b]) {
      expect(
        lib.notes('b').map((n) => n['body']),
        unorderedEquals(['Escrito no Linux.', 'Texto do tablet.']),
      );
    }
  });
  test(
    'Bundled dictionaries switch languages on the shared Dart worker',
    () async {
      for (final x in [('pt', 'coração'), ('en', 'heart')]) {
        final results = await dictionaryCheck(x.$1, [x.$2, 'zzzzzxy']);
        expect(results.keys, ['zzzzzxy']);
      }
    },
  );
  test('save snapshots remain distinct while typing', () async {
    final wait = Completer<void>();
    final db = await example();
    final writes = <Entry>[];
    final live = Library((method, args) async {
      if (method == 'load')
        return {
          'version': 'v0',
          'items': db.items,
          'preferences': {'note': db.selected},
        };
      writes.add(args);
      if (writes.length == 1) await wait.future;
      return {'version': 'v' + writes.length.toString()};
    });
    await live.load();
    live.change(live.note, 'body', 'Um');
    final first = live.save();
    await Future<void>.delayed(Duration.zero);
    live.change(live.note, 'body', 'Dois');
    wait.complete();
    await first;
    await live.save();
    expect(writes.first['items'][2]['body'], 'Um');
    expect(writes.last['items'][2]['body'], 'Dois');
    expect(
      writes.last['items'][2]['past'],
      contains(writes.first['items'][2]['rev']),
    );
    expect(writes.last['version'], 'v1');
  });

  testWidgets('toolbar, composition, review, focus and switching notes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 790);
    tester.view.devicePixelRatio = 1;
    final db = await example();
    await tester.pumpWidget(Folio(db));
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('body'));
    await tester.enterText(field, 'Clara e Clara');
    final c = tester.widget<TextField>(field).controller!;
    c.value = const TextEditingValue(
      text: 'Clara e Clara',
      selection: TextSelection(baseOffset: 0, extentOffset: 5),
      composing: TextRange(start: 0, end: 5),
    );
    await tester.pump();
    expect(
      c
          .buildTextSpan(context: tester.element(field), withComposing: true)
          .toPlainText(),
      c.text,
    );
    await tester.tap(find.byTooltip('Negrito'));
    await tester.pump();
    expect(c.text, '**Clara** e Clara');
    await tester.tap(find.byTooltip('Repetições'));
    await tester.pumpAndSettle();
    expect(find.text('clara × 2'), findsOneWidget);
    await tester.tap(find.text('clara × 2'));
    await tester.pump();
    expect(c.selection.textInside(c.text), 'Clara');
    await tester.tap(find.byTooltip('Modo foco'));
    await tester.pumpAndSettle();
    expect(find.text('MEUS LIVROS'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nova nota'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('title')), 'Nova cena');
    await tester.enterText(field, 'Um céu azul.');
    await tester.pump(const Duration(seconds: 1));
    expect(db.note['body'], 'Um céu azul.');
    expect(db.note['title'], 'Nova cena');
    await tester.tap(find.text('Configurações'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OLED'));
    await tester.pumpAndSettle();
    expect(db.theme, 'oled');
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('phone drawer, IME resize, physical keyboard and language', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 810);
    tester.view.devicePixelRatio = 1;
    final db = await example();
    await tester.pumpWidget(Folio(db));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Biblioteca'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nova nota'));
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('body'));
    await tester.enterText(field, 'A canção do rio');
    final controller = tester.widget<TextField>(field).controller!;
    controller.selection = const TextSelection(baseOffset: 2, extentOffset: 8);
    tester.view.viewInsets = const FakeViewPadding(bottom: 430);
    await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(controller.text, 'A **canção** do rio');
    tester.view.resetViewInsets();
    tester.view.physicalSize = const Size(1024, 700);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(field).controller!.text,
      'A **canção** do rio',
    );
    await tester.tap(find.text('Configurações'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('MY BOOKS'), findsOneWidget);
    expect(db.note['body'], 'A **canção** do rio');
    await tester.pumpWidget(const SizedBox());
  });
}
