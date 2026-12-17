import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:writer/library/records.dart';
import 'package:writer/library/library.dart';
import 'package:writer/library/storage.dart';

import 'storage_test.dart' show book, note;

void main() {
  late Directory home;
  late LocalStore store;
  setUp(() {
    home = Directory.systemTemp.createTempSync('folio-reliability-');
    store = LocalStore(home);
  });
  tearDown(() => home.deleteSync(recursive: true));

  test('A preference can be retried without toggling it twice', () async {
    var writes = 0;
    final db = Library((op, args) async {
      if (op == 'preference' && ++writes == 1) {
        throw const FileSystemException('Storage unavailable');
      }
      return store.call(op, args);
    });
    await db.load();
    await expectLater(
      db.prefer('theme', 'oled'),
      throwsA(isA<FileSystemException>()),
    );
    expect(db.theme, 'oled');
    await db.prefer('theme', 'oled');
    await db.prefer('theme', 'oled');
    expect(writes, 2);
    final reopened = Library(store.call);
    await reopened.load();
    expect(reopened.theme, 'oled');
  });

  test(
    'Damaged preferences are isolated from the library and kept before repair',
    () async {
      await store.call('save', {
        'version': '',
        'items': [book, note],
      });
      final settings = File('${home.path}/settings.json')
        ..writeAsStringSync('{"lang":');
      final db = Library(store.call);
      await db.load();
      expect(db.invalidPreferences, isTrue);
      expect(db.note['body'], note['body']);
      expect(settings.readAsStringSync(), '{"lang":');
      await db.prefer('lang', 'en');
      final backup = home.listSync().whereType<File>().singleWhere(
        (f) => f.path.contains('settings.invalid-'),
      );
      expect(backup.readAsStringSync(), '{"lang":');
      await db.load();
      expect(db.invalidPreferences, isFalse);
      expect(db.pt, isFalse);
    },
  );

  test('Invalid library never triggers creation of sample books', () async {
    final library = File('${home.path}/library.json')..writeAsStringSync('[]');
    await expectLater(Library(store.call).load(), throwsFormatException);
    expect(library.readAsStringSync(), '[]');
  });

  test(
    'Reject binary and oversized imports before adding any records',
    () async {
      final db = Library(store.call);
      await db.load();
      final count = db.items.length;
      for (final body in ['ABC\x00DEF', 'a' * limit]) {
        expect(
          () => db.importMarkdown('issue.md', body),
          throwsFormatException,
        );
        expect(db.dirty, isFalse);
        expect(db.items, hasLength(count));
      }
      final bookId = db.books.last['id'];
      final note = db.importMarkdown(
        'new.md',
        '# Livro\r\n\r\n🍃',
        bookId: bookId,
      );
      expect(note['book'], bookId);
      expect(db.markdown(note), '# Livro\n\n🍃');
    },
  );

  test('Export names respect grapheme boundaries and the previous export survives bad targets', () async {
    final db = Library();
    const family = '👩‍👧';
    expect(db.exportName({...note, 'title': 'Lua / Sol.md'}), 'Lua - Sol.md');
    final name = db.exportName({...note, 'title': family * 50});
    expect(utf8.encode(name).length, lessThanOrEqualTo(255));
    expect(name, endsWith('$family.md'));
    final path = '${home.path}/$name';
    await LocalStore.exportMarkdown(path, 'Versão um');
    await LocalStore.exportMarkdown(path, 'Versão dois');
    final alias = Link('${home.path}/alias.md')..createSync(path);
    await expectLater(
      LocalStore.exportMarkdown(alias.path, 'Nada'),
      throwsA(isA<FileSystemException>()),
    );
    expect(File(path).readAsStringSync(), 'Versão dois');
    expect(home.listSync(), hasLength(2));
  });

  test('A broken Markdown mirror cannot block an edit or a deletion', () async {
    await store.call('save', {
      'version': '',
      'items': [book, note],
    });
    final db = Library(store.call);
    await db.load();
    final md = File('${home.path}/Markdown/b/n.md');
    final external = File('${home.path}/other.md')..writeAsStringSync('Other');
    md.deleteSync();
    final link = Link(md.path)..createSync(external.path);
    db.change(db.note, 'body', 'O texto importante');
    await db.save();
    expect(db.mirrorPending, isTrue);
    expect(db.dirty, isFalse);
    expect(external.readAsStringSync(), 'Other');
    link.deleteSync();
    final reopened = Library(store.call);
    await reopened.load();
    expect(reopened.note['body'], 'O texto importante');
    expect(reopened.mirrorPending, isFalse);
    expect(md.readAsStringSync(), reopened.markdown(reopened.note));
    expect(File('${home.path}/markdown.pending').existsSync(), isFalse);

    final row = reopened.note;
    reopened.change(row, 'archived', true);
    await reopened.save();
    final parent = md.parent.renameSync('${home.path}/other');
    final alias = Link('${home.path}/Markdown/b')..createSync(parent.path);
    await reopened.deleteArchived(row);
    expect(reopened.mirrorPending, isTrue);
    expect(File('${parent.path}/n.md').existsSync(), isTrue);
    alias.deleteSync();
    parent.renameSync('${home.path}/Markdown/b');
    await reopened.load();
    expect(reopened.hasNote, isFalse);
    expect(md.existsSync(), isFalse);
    expect(reopened.mirrorPending, isFalse);
  });

  test('Concurrent writers cannot both replace the same version', () async {
    Future<bool> save(String text) async {
      try {
        await LocalStore(home).call('save', {
          'version': '',
          'items': [
            book,
            {...note, 'body': text},
          ],
        });
        return true;
      } on StateError {
        return false;
      }
    }

    final results = await Future.wait([save('A'), save('B'), save('C')]);
    expect(results.where((won) => won), hasLength(1));
    final saved = (await store.call('load', {}))['items'].last;
    expect(
      File('${home.path}/Markdown/b/n.md').readAsStringSync(),
      '# Cena\n\n${saved['body']}',
    );
  });

  test(
    'A delayed sync cannot overwrite typing or race a background save',
    () async {
      await store.call('save', {
        'version': '',
        'items': [book, note],
      });
      final started = Completer<void>(), release = Completer<void>();
      final db = Library((op, args) async {
        if (op != 'delay') return store.call(op, args);
        started.complete();
        await release.future;
        return store.call('received', {
          'version': args['version'],
          'items': [
            book,
            note,
            {...note, 'id': 'remote', 'rev': 'z'},
          ],
        });
      });
      await db.load();
      final sync = db.sync('delay', {});
      await started.future;
      db.change(db.note, 'body', 'Ainda escrevendo.');
      final backgroundSave = db.save();
      release.complete();
      expect(await sync, isFalse);
      await backgroundSave;
      final other = Library(store.call);
      await other.load();
      expect(other.note['body'], 'Ainda escrevendo.');
      expect(other.notes('b').length, 2);
      expect(db.version, other.version);
      expect(db.dirty, isFalse);
    },
  );

  test(
    'A newer revision carries forward conflict history in both directions',
    () {
      final side = {...note, 'rev': 'z', 'body': 'Outra cena'};
      final next = {
        ...note,
        'rev': 'b',
        'past': ['x', 'a'],
        'body': 'Continuação',
      };
      final resolved = mergeRows([book, note], [book, side]);
      for (final result in [
        mergeRows(resolved, [book, next]),
        mergeRows([book, next], resolved),
      ]) {
        expect(result[1]['past'], contains('z'));
        expect(mergeRows(result, [book, side]), result);
        expect(result, hasLength(3));
      }
      for (final invalid in [
        {
          ...note,
          'past': ['a'],
        },
        {...note, 'body': 'Same revision, different text'},
        {
          ...note,
          'rev': 'x',
          'past': ['a'],
        },
        {...note, 'book': 'root'},
      ]) {
        expect(
          () => mergeRows([book, note], [book, invalid]),
          throwsFormatException,
        );
      }
    },
  );

  test(
    'UTF-8 signatures and Mac line breaks do not become manuscript text',
    () async {
      final db = Library(store.call);
      await db.load();
      final row = db.importMarkdown('a.md', '\uFEFF# História\r\rOlá!\rFim.');
      expect(db.markdown(row), '# História\n\nOlá!\nFim.');
    },
  );
}
