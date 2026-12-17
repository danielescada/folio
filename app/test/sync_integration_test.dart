import 'dart:io';
import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:writer/library/library.dart';
import 'package:writer/library/storage.dart';
import 'package:writer/sync/cloud.dart';
import 'package:writer/sync/linux_bluetooth.dart';
import 'package:writer/sync/wire.dart';

import 'cloud_test.dart' show InMemoryCloud;
import 'protocol_test.dart' show socketPair;

// Exercise the actual binary protocol over local sockets, with the same
// commit order as a computer connecting to a phone. Neither endpoint uses
// a Bluetooth radio or the user's application data.
Future<List<Entry>> _desktop(int fd, List<Entry> rows) async {
  final link = LinuxLink(fd, timeout: 5);
  try {
    return await desktopExchange(link, rows, listen: false, android: true);
  } finally {
    await link.close();
  }
}

Future<void> _bluetooth(LocalStore desktop, LocalStore phone) async {
  final a = await desktop.call('load', {});
  final b = await phone.call('load', {});
  final (left, right) = socketPair();
  final mobile = LinuxLink(right, timeout: 5);
  try {
    final peer = Isolate.run(() => _desktop(left, a['items']));
    await androidExchange(
      mobile,
      b['items'],
      (rows) async => await phone.call('received', {
        'items': rows,
        'version': b['version'],
      }),
    );
    await desktop.call('received', {
      'items': await peer,
      'version': a['version'],
    });
  } finally {
    await mobile.close();
  }
}

void main() {
  test(
    'Offline edits and deletion converge across FOL1, folder and direct sync',
    () async {
      final root = Directory.systemTemp.createTempSync('folio-integration-');
      addTearDown(() => root.deleteSync(recursive: true));
      final pc = LocalStore(Directory('${root.path}/desktop'));
      final phone = LocalStore(Directory('${root.path}/phone'), mirror: false);
      final laptop = LocalStore(Directory('${root.path}/laptop'));
      final cloud = InMemoryCloud();
      final folder = {'folder': root.path};

      Future<Library> open(LocalStore store) async {
        final db = Library((method, args) async {
          if (method != 'cloud') return store.call(method, args);
          final local = await store.call('cloudState', {});
          final rows = await exchangeCloud(
            cloud,
            local['items'],
            local['device'],
          );
          return store.call('received', {
            'items': rows,
            'version': args['version'],
          });
        });
        await db.load();
        return db;
      }

      for (final s in [pc, phone, laptop]) {
        await s.call('save', {'version': '', 'items': []});
      }
      final a = await open(pc), b = await open(phone), c = await open(laptop);
      await a.prefer('editorFont', 'Literata');
      await b.prefer('editorFont', 'AtkinsonHyperlegibleNext');
      await b.prefer('showMarkdown', 'no');
      a.add('Viagem', 'root', '', id: 'book');
      a.add('A noite', 'book', '**Versão** inicial 🌙', id: 'note');
      a.ensureSelection();
      await a.save();
      await _bluetooth(pc, phone);
      await a.load();
      await b.load();
      expect(b.markdown(b.note), a.markdown(a.note));
      await b.sync('cloud', {});
      await c.sync('cloud', {});
      expect(c.markdown(c.note), a.markdown(a.note));

      const edits = ['No desktop **a lua**.', 'No portátil *a noite*.'];
      a.change(a.note, 'body', edits.first);
      c.change(c.note, 'body', edits.last);
      await c.sync('folder', folder);
      await a.sync('folder', folder);
      expect(a.newConflicts, 1);
      await _bluetooth(pc, phone);
      await a.load();
      await b.load();
      await b.sync('cloud', {});
      await c.sync('cloud', {});
      await c.sync('folder', folder);
      await a.sync('folder', folder);
      expect(a.newConflicts, 0);
      for (final db in [a, b, c]) {
        expect(db.notes('book').map((n) => n['body']), unorderedEquals(edits));
        expect(
          db.notes('book').where((n) => n['title'] == 'A noite (2)'),
          hasLength(1),
        );
      }
      expect(a.prefs['editorFont'], 'Literata');
      expect(b.prefs['editorFont'], 'AtkinsonHyperlegibleNext');
      expect(c.prefs.containsKey('editorFont'), isFalse);
      expect(c.prefs.containsKey('showMarkdown'), isFalse);

      final book = b.book;
      b.change(book, 'archived', true);
      await b.deleteArchived(book);
      c.add('Outra página', 'book', 'Rascunho sem conexão');
      await b.sync('cloud', {});
      await c.sync('cloud', {});
      await c.sync('folder', folder);
      await a.sync('folder', folder);
      await _bluetooth(pc, phone);
      for (final s in [pc, phone, laptop]) {
        final db = await open(s);
        expect(db.items, isEmpty);
        expect(db.hasNote, isFalse);
        final data = File('${s.home.path}/library.json').readAsStringSync();
        for (final content in [...edits, 'Rascunho sem conexão', 'A noite']) {
          expect(data, isNot(contains(content)));
        }
        expect(
          s.home.listSync(recursive: true).where((f) => f.path.endsWith('.md')),
          isEmpty,
        );
      }
    },
    skip: !Platform.isLinux,
  );
}
