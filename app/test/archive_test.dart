import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:writer/library/library.dart';
import 'package:writer/main.dart';
import 'package:writer/library/records.dart';
import 'package:writer/library/storage.dart';

import 'widget_test.dart' show example;

Future<Library> singleBook() async {
  final db = Library(
    (method, args) async => switch (method) {
      'load' => {'items': [], 'version': 'empty'},
      'save' => {'version': 'saved'},
      _ => true,
    },
  );
  await db.load();
  final book = db.add('Jardim', 'root', '');
  db.add('Luz', book['id'], 'Texto secreto');
  db.ensureSelection();
  await db.save();
  return db;
}

void main() {
  test('Deletion scrubs text and Markdown, propagates to older copies and survives reload', () async {
    final temp = Directory.systemTemp.createTempSync('folio-delete');
    addTearDown(() => temp.deleteSync(recursive: true));
    final store = LocalStore(Directory(temp.path + '/writer'));
    final other = LocalStore(Directory(temp.path + '/mobile'), mirror: false);
    final folder = {'folder': temp.path};
    for (final s in [store, other]) {
      await s.call('save', {'version': '', 'items': []});
    }
    final db = Library(store.call), offline = Library(other.call);
    await db.load();
    await offline.load();
    expect(db.books, isEmpty);
    db.add('Jardim', 'root', '', id: 'book');
    db.add('Luz', 'book', 'Texto secreto', id: 'note');
    db.add('Noite', 'book', 'Texto da noite', id: 'night');
    db.ensureSelection();
    await db.sync('folder', folder);
    await offline.sync('folder', folder);
    offline.change(offline.note, 'body', 'Edição sem conexão');
    offline.add('Outro', 'book', 'Texto novo');
    final first = db.note;
    final mirror = File(temp.path + '/writer/Markdown/book/note.md');
    expect(mirror.existsSync(), isTrue);
    await expectLater(db.deleteArchived(first), throwsStateError);
    db.change(first, 'archived', true);
    db.ensureSelection();
    await db.deleteArchived(first);
    expect(db.items.length, 2);
    expect(mirror.existsSync(), isFalse);
    expect(db.note['id'], 'night');
    final last = db.book;
    db.change(db.note, 'archived', true);
    db.change(last, 'archived', true);
    db.ensureSelection();
    expect(db.current, isNull);
    await db.deleteArchived(last);
    expect(db.items, isEmpty);
    final saved = File(temp.path + '/writer/library.json').readAsStringSync();
    for (final value in ['Luz', 'Jardim', 'Texto secreto', 'Texto da noite']) {
      expect(saved, isNot(contains(value)));
    }
    await db.sync('folder', folder);
    await offline.sync('folder', folder);
    expect(offline.items, isEmpty);
    await db.sync('folder', folder);
    final reloaded = Library(store.call);
    await reloaded.load();
    expect(reloaded.items, isEmpty);
    expect(reloaded.current, isNull);
    expect(reloaded.archived, isEmpty);
  });
  test('Both merge orders suppress stale deleted records', () async {
    final db = await singleBook();
    final old = [db.book, db.note];
    final gone = [db.book, deletion(db.note)];
    final one = mergeRows(old, gone), two = mergeRows(gone, old);
    expect(one, two);
    expect(two.last['body'], '');
    expect(two.last['deleted'], true);
    expect(mergeRows(two, old), two);
  });

  testWidgets('Empty library, cancel, restore and permanent delete', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1180, 790);
    tester.view.devicePixelRatio = 1;
    final db = await singleBook();
    await tester.pumpWidget(Folio(db));
    await tester.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    Future<void> archiveBook() async {
      await tap(find.byTooltip('Opções do livro'));
      await tap(find.text('Arquivar livro'));
      expect(find.text('Biblioteca vazia'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      await tap(find.text('Arquivo'));
    }

    expect(
      tester.getCenter(find.text('Arquivo')).dy,
      greaterThan(tester.getCenter(find.text('Sincronizar')).dy),
    );
    expect(
      tester.getCenter(find.text('Arquivo')).dy,
      lessThan(tester.getCenter(find.text('Configurações')).dy),
    );
    await archiveBook();
    await tap(find.byTooltip('Excluir permanentemente'));
    expect(find.text('Excluir livro permanentemente?'), findsOneWidget);
    await tap(find.text('Cancelar'));
    expect(db.items.length, 2);
    await tap(find.byTooltip('Restaurar'));
    expect(db.note['title'], 'Luz');
    await tap(find.byTooltip('Opções da nota'));
    await tap(find.text('Arquivar nota'));
    expect(db.hasNote, isFalse);
    await tap(find.text('Arquivo'));
    await tap(find.byTooltip('Excluir permanentemente'));
    expect(find.text('Excluir nota permanentemente?'), findsOneWidget);
    await tap(find.text('Excluir permanentemente'));
    expect(find.text('Arquivo vazio'), findsOneWidget);
    await tap(find.byTooltip('Fechar'));
    expect(db.items.length, 1);
    await archiveBook();
    await tap(find.byTooltip('Excluir permanentemente'));
    await tap(find.text('Excluir permanentemente'));
    await tap(find.byTooltip('Fechar'));
    expect(db.items, isEmpty);
    await tap(find.text('Novo livro'));
    await tester.enterText(find.byType(TextFormField), 'Livro novo');
    await tap(find.text('Confirmar'));
    expect(db.book['title'], 'Livro novo');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('Settings rows and cloud icons', (tester) async {
    tester.view.physicalSize = const Size(1120, 720);
    tester.view.devicePixelRatio = 1;
    final db = await example();
    await tester.pumpWidget(Folio(db));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Configurações'));
    await tester.pumpAndSettle();
    final panel = find.byType(AlertDialog);
    expect(
      find.descendant(of: panel, matching: find.text('Arquivo')),
      findsNothing,
    );
    Offset center(String text) => tester.getCenter(find.text(text));
    expect(center('Claro').dy, center('OLED').dy);
    expect(center('Escuro').dx, greaterThan(center('Claro').dx));
    expect(center('English').dy, center('Português').dy);
    expect(center('English').dy, greaterThan(center('OLED').dy));
    expect(center('Atalhos').dy, greaterThan(center('English').dy));
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Shortcuts'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sync'));
    await tester.pumpAndSettle();
    expect(find.byType(CloudIcon), findsNWidgets(4));
  });
}
