import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:writer/library/storage.dart';
import 'package:writer/library/records.dart';

const book = <String, dynamic>{
  'id': 'b',
  'book': 'root',
  'title': 'Livro',
  'body': '',
  'rev': 'r',
  'past': [],
};
const note = <String, dynamic>{
  'id': 'n',
  'book': 'b',
  'title': 'Cena',
  'body': 'Até amanhã.',
  'rev': 'a',
  'past': ['x'],
};

void main() {
  late Directory home;
  late LocalStore store;
  setUp(() {
    home = Directory.systemTemp.createTempSync('folio-store-');
    store = LocalStore(home);
  });
  tearDown(() => home.deleteSync(recursive: true));
  test('Legacy library, Android preferences and atomic writes', () async {
    final file = File(home.path + '/library.json');
    final original = {
      'version': 'v-04',
      'items': [book, note],
    };
    file.writeAsStringSync(jsonEncode(original));
    final android = LocalStore(
      home,
      mirror: false,
      legacyPrefs: {'theme': 'oled', 'note': 'n'},
    );
    final data = await android.call('load', {});
    expect(data['preferences']['theme'], 'oled');
    expect(data['items'], [book, note]);
    expect(file.readAsStringSync(), jsonEncode(original));
    await android.call('preference', {'key': 'lang', 'value': 'en'});
    expect((await store.call('load', {}))['preferences'], {
      'theme': 'oled',
      'note': 'n',
      'lang': 'en',
    });
    await android.call('save', original);
    expect(Directory(home.path + '/Markdown').existsSync(), isFalse);
    expect(jsonDecode(file.readAsStringSync())['version'], isNot('v-04'));
    await expectLater(store.call('save', original), throwsStateError);
  });
  test(
    'Linux mirrors and permissions; invalid data cannot overwrite state',
    () async {
      final state = await store.call('save', {
        'items': [book, note],
        'version': '',
      });
      final md = File(home.path + '/Markdown/b/n.md');
      expect(md.readAsStringSync(), '# Cena\n\nAté amanhã.');
      if (Platform.isLinux) expect(md.statSync().mode & 63, 0);
      for (final rows in [
        [book, note, note],
        [note],
        [
          book,
          {...note, 'id': '../bad'},
        ],
        [
          book,
          {
            ...note,
            'past': [null],
          },
        ],
        [
          book,
          {...note, 'archived': 3},
        ],
      ]) {
        await expectLater(
          store.call('save', {'items': rows, 'version': state['version']}),
          throwsFormatException,
        );
      }
      expect((await store.call('load', {}))['items'], [book, note]);
    },
  );
  test(
    'Malformed cloud snapshot and symlinks do not replace local data',
    () async {
      final dir = Directory(home.path + '/Folio-v1')..createSync();
      final bad = File(dir.path + '/bad.folio')..writeAsStringSync('not JSON');
      final state = await store.call('save', {
        'items': [book, note],
        'version': '',
      });
      Future<dynamic> sync() => store.call('folder', {
        'folder': home.path,
        'version': state['version'],
      });
      await expectLater(sync(), throwsFormatException);
      bad.deleteSync();
      Link(bad.path).createSync(home.path + '/library.json');
      await expectLater(sync(), throwsFormatException);
      expect((await store.call('load', {}))['version'], state['version']);
    },
  );
  test('Legacy conflict suffix, revisions, archive and repeat merge', () {
    final edited = {...note, 'rev': 'b', 'body': 'Novo texto'};
    final result = mergeRows([book, note], [book, edited]);
    expect(result.last['title'], 'Cena (2)');
    expect(mergeRows(result, [book, edited]), result);
    expect(mergeRows([book, edited], [book, note]), result);
    final tombstone = {
      ...note,
      'archived': true,
      'rev': 'c',
      'past': ['x', 'a'],
    };
    expect(mergeRows([book, note], [book, tombstone]).last['archived'], true);
    expect(mergeRows([book, tombstone], [book, note]).last['archived'], true);
  });
}
