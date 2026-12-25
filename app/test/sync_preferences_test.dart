import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:writer/sync/authorization.dart';
import 'package:writer/sync/cloud.dart';
import 'package:writer/main.dart';
import 'package:writer/library/library.dart';

import 'widget_test.dart' show example;
import 'cloud_test.dart' show InMemoryCloud;

void main() {
  test(
    'Automatic and quick sync stop before writing to an unfamiliar destination',
    () async {
      final files = InMemoryCloud();
      final db = await example();
      final device = '1' * 32;
      await expectLater(
        exchangeCloud(files, db.items, device, requirePrevious: true),
        throwsA(
          isA<CloudFailure>().having((e) => e.code, 'code', 'destination'),
        ),
      );
      expect(files.writes, 0);
      await exchangeCloud(files, db.items, device);
      await exchangeCloud(files, db.items, device, requirePrevious: true);
      expect(files.writes, 1);
      files.data.clear();
      await expectLater(
        exchangeCloud(files, db.items, device, requirePrevious: true),
        throwsA(isA<CloudFailure>()),
      );
      expect(files.writes, 1);
    },
  );
  test('A background result cannot overwrite newer local work', () async {
    final db = await example();
    db.change(db.note, 'body', 'During transfer');
    expect(await db.sync('received', {}, expectedVersion: db.version), isFalse);
    await db.save();
    expect(await db.sync('received', {}, expectedVersion: 'earlier'), isFalse);
    expect(db.note['body'], 'During transfer');
  });
  test('Desktop redirects use separate state and PKCE for each login', () {
    for (final name in [dropbox, oneDrive, drive]) {
      const address = 'http://127.0.0.1:7123/';
      Map<String, String> query() =>
          OAuth(name, 'example').loginUrl(redirect: address).queryParameters;
      final login = query();
      expect(login['state'], isNotEmpty);
      expect(login['state'], isNot(query()['state']));
      expect(login['code_challenge_method'], 'S256');
      expect(login['redirect_uri'], address);
      expect(login.containsKey('client_secret'), isFalse);
    }
  });
  testWidgets(
    'A confirmed folder becomes the shortcut, without enabling auto sync',
    (t) async {
      t.view.physicalSize = const Size(1260, 940);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final source = await example();
      var exchanges = 0;
      final db = Library((op, data) async {
        if (op == 'preference') return true;
        if (op == 'folder') {
          expect(data['folder'], '/test');
          exchanges++;
        }
        return {
          'items': source.items,
          'version': 'v$exchanges',
          'preferences': {
            'lang': 'en',
            'Dropbox': '/test',
            'note': source.selected,
          },
        };
      });
      await db.load();
      await t.pumpWidget(Folio(db));
      await t.pumpAndSettle();
      for (final label in [
        'Sync',
        'Dropbox',
        'Use previous folder',
        'Confirm and sync',
        'Sync',
        'Sync now · Dropbox',
      ]) {
        await t.tap(find.text(label));
        await t.pumpAndSettle();
      }
      expect(exchanges, 2);
      expect(db.prefs['syncVersion'], 'v2');
      expect(db.prefs['syncAuto'], isNot('Dropbox'));
      await t.pumpWidget(const SizedBox());
    },
  );
}
