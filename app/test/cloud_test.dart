import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:writer/sync/authorization.dart';
import 'package:writer/sync/cloud.dart';
import 'package:writer/library/records.dart';
import 'package:writer/main.dart';
import 'package:material_ui/material_ui.dart';

import 'widget_test.dart' show example;

class InMemoryCloud implements CloudFiles {
  final data = <String, Uint8List>{};
  var writes = 0;
  @override
  Future<List<RemoteFile>> list() async => [
    for (final e in data.entries) RemoteFile(e.key, e.key, e.value.length),
  ];
  @override
  Future<Uint8List> read(RemoteFile file) async => data[file.id]!;
  @override
  Future<void> write(String name, Uint8List bytes, RemoteFile? previous) async {
    writes++;
    data[name] = bytes;
  }
}

WebResult jsonResult(Object data, [int status = 200]) =>
    WebResult(status, utf8.encode(jsonEncode(data)));
void main() {
  final id = 'a' * 32;
  final name = '$id.folio';
  final book = <String, dynamic>{
    'id': 'book',
    'book': 'root',
    'title': 'Livro',
    'body': '',
    'rev': 'a',
    'past': [],
  };
  final note = <String, dynamic>{
    'id': 'note',
    'book': 'book',
    'title': 'Nota',
    'body': '**Ação** 🌿',
    'rev': 'b',
    'past': [],
  };
  final data = encodeDocument([book, note]);
  test('Non-JSON service errors do not leak content or suggest changing credentials', () async {
    for (final (status, code) in [(429, 'rate'), (502, 'network')]) {
      final client = OAuth(
        dropbox,
        'test',
        send: (m, u, h, b) async =>
            WebResult(status, utf8.encode('<html>Service unavailable</html>')),
      );
      await expectLater(
        client.refresh('placeholder'),
        throwsA(isA<CloudFailure>().having((e) => e.code, 'code', code)),
      );
    }
  });

  test('MEGA clears temporary login data on a failed listing', () async {
    final fields = <String, dynamic>{
      'Email': 'user@example.test',
      'Password': 'test',
    };
    final service = MegaCloud(fields, invoke: (args) async => {});
    await expectLater(service.list(), throwsA(isA<CloudFailure>()));
    expect(fields, isEmpty);
  });

  test('OneDrive never updates an existing item without its version', () async {
    final service = RestCloud(
      oneDrive,
      'test',
      send: (m, u, h, b) async => fail('unguarded upload'),
    );
    await expectLater(
      service.write(name, data, RemoteFile(name, 'id', data.length)),
      throwsA(isA<CloudFailure>().having((e) => e.code, 'code', 'conflict')),
    );
  });
  final changed = [
    book,
    {
      ...note,
      'title': 'Outra cena',
      'rev': 'c',
      'past': ['b'],
    },
  ];

  test('Read all devices but skip byte-identical uploads', () async {
    final files = InMemoryCloud();
    await exchangeCloud(files, [book, note], id);
    await exchangeCloud(files, [book, note], id);
    expect(files.writes, 1);
    await exchangeCloud(files, changed, 'b' * 32);
    final merged = await exchangeCloud(files, [book, note], id);
    expect(merged.last['title'], 'Outra cena');
    expect(files.writes, 3);
    await exchangeCloud(files, merged, id);
    expect(files.writes, 3);
  });

  test(
    'Incomplete pages, repeated cursors and malformed files stop before upload',
    () async {
      for (final page in [
        {'files': [], 'incompleteSearch': true},
        {'files': [], 'nextPageToken': 'repeat'},
        {
          'files': [
            {'name': name, 'id': 'a', 'size': 'unknown'},
          ],
        },
        {
          'files': [
            {'name': name, 'id': 'a', 'size': '8'},
            {'name': name, 'id': 'a', 'size': '8'},
          ],
        },
      ]) {
        var calls = 0;
        final service = RestCloud(
          drive,
          'test',
          send: (method, uri, h, b) async {
            expect(method, 'GET');
            expect(uri.path, '/drive/v3/files');
            expect(uri.queryParameters['fields'], contains('incompleteSearch'));
            calls++;
            return jsonResult(page);
          },
        );
        await expectLater(
          exchangeCloud(service, [book, note], id),
          throwsA(isA<CloudFailure>()),
        );
        expect(calls, lessThanOrEqualTo(2));
      }
    },
  );
  test(
    'Two devices reuse snapshots and preserve edits, archives and deletions',
    () async {
      final files = InMemoryCloud();
      await exchangeCloud(files, [book, note], id);
      final other = await exchangeCloud(files, [], 'b' * 32);
      expect(other.last['body'], note['body']);
      final edited = <String, dynamic>{
        ...note,
        'rev': 'c',
        'body': 'Revisão',
        'archived': true,
        'past': ['b'],
      };
      await exchangeCloud(files, [book, edited], 'b' * 32);
      final combined = await exchangeCloud(files, [book, note], id);
      expect(combined.last['archived'], true);
      expect(combined.last['body'], 'Revisão');
      expect(files.data.keys, hasLength(2));
      await exchangeCloud(files, [book, deletion(edited)], id);
      final merged = await exchangeCloud(files, other, 'b' * 32);
      expect(merged.last['deleted'], true);
      expect(merged.last['body'], isEmpty);
    },
  );
  test('Invalid remote data stops the operation before publication', () async {
    final files = InMemoryCloud();
    files.data['unrelated.folio'] = utf8.encode('arbitrary file');
    files.data[name] = utf8.encode('{"corrupt":true}');
    await expectLater(
      exchangeCloud(files, [book], id),
      throwsA(isA<CloudFailure>()),
    );
    expect(files.writes, 0);
    files.data.remove(name);
    expect(await exchangeCloud(files, [book], id), [book]);
    expect(utf8.decode(files.data['unrelated.folio']!), 'arbitrary file');
  });

  test(
    'Dropbox pagination, download by ID and revision-guarded upload',
    () async {
      var requests = 0;
      final remote = RestCloud(
        dropbox,
        'test',
        send: (method, url, headers, bytes) async {
          requests++;
          expect(headers['Authorization'], 'Bearer test');
          if (url.path.endsWith('list_folder'))
            return jsonResult({
              'entries': [],
              'cursor': 'next',
              'has_more': true,
            });
          if (url.path.endsWith('continue')) {
            expect(jsonDecode(utf8.decode(bytes!))['cursor'], 'next');
            return jsonResult({
              'entries': [
                {
                  'name': name,
                  'id': 'id:test',
                  'size': data.length,
                  'rev': 'v1',
                },
              ],
              'has_more': false,
            });
          }
          final args = jsonDecode(headers['Dropbox-API-Arg']!);
          if (url.path.endsWith('download')) {
            expect(args['path'], 'id:test');
            return WebResult(200, data);
          }
          expect(args['mode']['update'], 'v1');
          expect(args['path'], '/' + name);
          expect(jsonDecode(utf8.decode(bytes!)).last['body'], note['body']);
          return jsonResult({});
        },
      );
      expect(
        (await exchangeCloud(remote, changed, id)).last['body'],
        note['body'],
      );
      expect(requests, 4);
    },
  );

  test(
    'Drive app data multipart create, direct media update and read',
    () async {
      var exists = false;
      final remote = RestCloud(
        drive,
        'test',
        send: (method, url, headers, bytes) async {
          if (url.path == '/drive/v3/files') {
            expect(url.queryParameters['spaces'], 'appDataFolder');
            return jsonResult({
              'files': [
                if (exists)
                  {
                    'id': 'myfile',
                    'name': name,
                    'size': data.length.toString(),
                  },
              ],
            });
          }
          if (url.path == '/drive/v3/files/myfile') {
            expect(url.queryParameters['alt'], 'media');
            return WebResult(200, data);
          }
          if (!exists) {
            expect(method, 'POST');
            expect(url.queryParameters['uploadType'], 'multipart');
            expect(
              utf8.decode(bytes!),
              contains('"parents":["appDataFolder"]'),
            );
            exists = true;
          } else {
            expect(method, 'PATCH');
            expect(url.path.endsWith('/myfile'), isTrue);
            expect(url.queryParameters['uploadType'], 'media');
          }
          return jsonResult({});
        },
      );
      await exchangeCloud(remote, [book, note], id);
      expect(
        (await exchangeCloud(remote, changed, id)).last['title'],
        'Outra cena',
      );
    },
  );

  test(
    'OneDrive strips the bearer on download and guards changed files',
    () async {
      var writes = 0;
      final remote = RestCloud(
        oneDrive,
        'test',
        send: (method, url, headers, bytes) async {
          if (url.host == 'download.example') {
            expect(headers.containsKey('Authorization'), isFalse);
            return WebResult(200, data);
          }
          expect(url.host, 'graph.microsoft.com');
          if (url.path.endsWith('approot')) return jsonResult({'id': 'app'});
          if (url.path.endsWith('/children'))
            return jsonResult({
              'value': [
                {
                  'id': 'node',
                  'name': name,
                  'size': data.length,
                  'eTag': 'etag',
                },
              ],
            });
          if (method == 'GET')
            return WebResult(
              302,
              Uint8List(0),
              'https://download.example/content',
            );
          expect(headers['If-Match'], 'etag');
          writes++;
          return jsonResult({}, 412);
        },
      );
      await expectLater(
        exchangeCloud(remote, changed, id),
        throwsA(isA<CloudFailure>().having((e) => e.code, 'code', 'conflict')),
      );
      expect(writes, 1);
    },
  );

  test('Refuse cross-host pagination and expired authorization', () async {
    final remote = RestCloud(
      oneDrive,
      'test',
      send: (method, url, headers, bytes) async {
        expect(url.host, 'graph.microsoft.com');
        if (url.path.endsWith('approot')) return jsonResult({'id': 'app'});
        return jsonResult({
          'value': [],
          '@odata.nextLink': 'https://untrusted.example/?page=2',
        });
      },
    );
    await expectLater(remote.list(), throwsA(isA<CloudFailure>()));
    final expired = RestCloud(
      dropbox,
      'test',
      send: (m, u, h, b) async => jsonResult({}, 401),
    );
    await expectLater(
      expired.list(),
      throwsA(isA<CloudFailure>().having((e) => e.code, 'code', 'auth')),
    );
  });

  test('MEGA calls the native client and clears the sign-in fields', () async {
    final fields = <String, dynamic>{
      'Email': 'local@example.test',
      'Password': 'example',
    };
    final calls = <String>[];
    final remote = MegaCloud(
      fields,
      invoke: (args) async {
        calls.add(args['Op']);
        if (args['Op'] == 'list')
          return {
            'Files': [
              {'Name': name, 'ID': 'node', 'Size': data.length},
            ],
          };
        expect(args.containsKey('Password'), isFalse);
        if (args['Op'] == 'read') return {'Data': base64Encode(data)};
        expect(
          jsonDecode(utf8.decode(base64Decode(args['Data']))).last['body'],
          note['body'],
        );
        return {};
      },
    );
    await exchangeCloud(remote, changed, id);
    expect(fields, isEmpty);
    expect(calls, ['list', 'read', 'write']);
  });

  test(
    'OAuth PKCE binds the code to the verifier without exposing a secret',
    () async {
      for (final service in [drive, dropbox]) {
        late Uri login;
        final auth = OAuth(
          service,
          'app-id',
          secret: 'desktop-secret',
          send: (method, url, h, b) async {
            final form = Uri.splitQueryString(utf8.decode(b!));
            expect(
              pkceChallenge(form['code_verifier']!),
              login.queryParameters['code_challenge'],
            );
            expect(form['client_id'], 'app-id');
            expect(
              form['client_secret'],
              service == drive ? 'desktop-secret' : null,
            );
            return jsonResult({'access_token': 'ok'});
          },
        );
        login = auth.loginUrl(redirect: 'http://127.0.0.1:8312/');
        expect(login.toString(), isNot(contains('desktop-secret')));
        expect(login.queryParameters['code_challenge_method'], 'S256');
        expect(
          (await auth.code(
            'code',
            redirect: 'http://127.0.0.1:8312/',
          ))['access_token'],
          'ok',
        );
      }
    },
  );

  test(
    'Microsoft device code, pending approval and refresh remain distinct',
    () async {
      final auth = OAuth(
        oneDrive,
        'client-id',
        send: (method, uri, headers, data) async {
          final fields = Uri.splitQueryString(utf8.decode(data!));
          expect(uri.host, 'login.microsoftonline.com');
          if (uri.path.endsWith('devicecode')) {
            expect(fields['scope'], contains('Files.ReadWrite.AppFolder'));
            return jsonResult({'device_code': 'private', 'user_code': 'shown'});
          }
          if (fields['grant_type'] == 'refresh_token') {
            expect(fields['refresh_token'], 'old-grant');
            return jsonResult({
              'access_token': 'renewed',
              'refresh_token': 'new-grant',
            });
          }
          expect(fields['device_code'], 'private');
          return jsonResult({'error': 'authorization_pending'}, 400);
        },
      );
      final response = await auth.microsoftCode();
      expect(response['user_code'], 'shown');
      await expectLater(
        auth.microsoftFinish(response['device_code']),
        throwsA(isA<CloudFailure>().having((e) => e.code, 'code', 'pending')),
      );
      expect((await auth.refresh('old-grant'))['refresh_token'], 'new-grant');
    },
  );

  testWidgets(
    'Sync offers direct services plus existing folder selection on Linux',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      final db = await example();
      await tester.pumpWidget(Folio(db));
      await tester.pumpAndSettle();
      for (final provider in providers) {
        await tester.tap(find.text('Sincronizar'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(provider));
        await tester.pumpAndSettle();
        expect(find.text('Sincronizar diretamente'), findsOneWidget);
        expect(find.text('Selecionar pasta e sincronizar'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close).last);
        await tester.pumpAndSettle();
      }
      await tester.pumpWidget(const SizedBox());
    },
  );
}
