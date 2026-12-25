import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart' show listEquals;

import '../library/records.dart';

const dropbox = 'Dropbox',
    drive = 'Google Drive',
    mega = 'MEGA',
    oneDrive = 'OneDrive';
const providers = [dropbox, drive, mega, oneDrive];
final _snapshotName = RegExp(r'^[a-f0-9]{32}\.folio$');

/// Do not display server responses or exception URLs. They may contain tokens.
class CloudFailure implements Exception {
  final String code;
  const CloudFailure(this.code);
  @override
  String toString() => 'Cloud ($code)';
}

class RemoteFile {
  final String name, id;
  final int size;
  final String? revision;
  const RemoteFile(this.name, this.id, this.size, [this.revision]);
}

abstract interface class CloudFiles {
  Future<List<RemoteFile>> list();
  Future<Uint8List> read(RemoteFile file);
  Future<void> write(String name, Uint8List bytes, RemoteFile? previous);
}

// Devices never overwrite one another's files. Validate every remote before
// writing anything. This is the same revision/tombstone format as folder sync.
Future<List<Entry>> exchangeCloud(
  CloudFiles remote,
  List<Entry> local,
  String device, {
  bool requirePrevious = false,
}) async {
  final name = '$device.folio';
  if (!_snapshotName.hasMatch(name)) throw const CloudFailure('invalid');
  final snapshots =
      (await remote.list())
          .where((f) => _snapshotName.hasMatch(f.name))
          .toList()
        ..sort((a, b) => a.name.compareTo(b.name));
  // A revoked grant, changed account or incomplete listing must never
  // silently turn an established destination into a first upload.
  if (requirePrevious && !snapshots.any((file) => file.name == name)) {
    throw const CloudFailure('destination');
  }
  var rows = checkedRows(local);
  RemoteFile? previous;
  var total = 0;
  if (snapshots.length > 128) throw const CloudFailure('size');
  final seen = <String>{};
  for (final item in snapshots) {
    if (item.id.isEmpty || !seen.add(item.id))
      throw const CloudFailure('conflict');
    if (item.size < 0 || item.size > limit || (total += item.size) > 4 * limit)
      throw const CloudFailure('size');
  }
  Uint8List? lastUpload;
  for (final item in snapshots) {
    final bytes = await remote.read(item);
    if (item.size != bytes.length) throw const CloudFailure('conflict');
    rows = await Isolate.run(() => _combine(rows, bytes));
    if (item.name == name) {
      // MEGA may have more than one version after an interrupted upload.
      // Let its normal write path consolidate those versions.
      lastUpload = previous == null ? bytes : null;
      previous = item;
    }
  }
  final payload = await _prepareSnapshot(device, rows, lastUpload);
  if (payload != null) await remote.write(name, payload, previous);
  return rows;
}

Future<Uint8List?> _prepareSnapshot(
  String device,
  List<Entry> rows,
  Uint8List? previous,
) => Isolate.run(() {
  // Check that the merged snapshot also fits inside library.json.
  final overhead = encodeDocument({'version': device, 'items': []}).length - 2;
  final data = utf8.encode(jsonEncode(rows));
  if (data.length + overhead > limit) throw const CloudFailure('size');
  return listEquals(data, previous) ? null : data;
});

List<Entry> _combine(List<Entry> local, Uint8List bytes) {
  try {
    return mergeRows(local, checkedRows(jsonDecode(utf8.decode(bytes))));
  } catch (_) {
    throw const CloudFailure('invalid');
  }
}

class WebResult {
  final int status;
  final Uint8List bytes;
  final String? location;
  WebResult(this.status, this.bytes, [this.location]);
  Entry get json {
    try {
      final value = jsonDecode(utf8.decode(bytes));
      if (value is Entry) return value;
    } on FormatException {
      throw const CloudFailure('invalid');
    }
    throw const CloudFailure('invalid');
  }
}

typedef Transport =
    Future<WebResult> Function(
      String method,
      Uri uri,
      Map<String, String> headers,
      List<int>? data,
    );
Future<WebResult> sendHttps(
  String method,
  Uri uri,
  Map<String, String> headers,
  List<int>? data,
) async {
  if (uri.scheme != 'https' || uri.userInfo.isNotEmpty || uri.port != 443)
    throw const CloudFailure('invalid');
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final request = await client.openUrl(method, uri);
    request.followRedirects = false;
    headers.forEach(request.headers.set);
    if (data != null) {
      request.contentLength = data.length;
      request.add(data);
    }
    final response = await request.close().timeout(const Duration(seconds: 60));
    final out = BytesBuilder(copy: false);
    await for (final block in response.timeout(const Duration(seconds: 30))) {
      if (out.length + block.length > limit) throw const CloudFailure('size');
      out.add(block);
    }
    return WebResult(
      response.statusCode,
      out.takeBytes(),
      response.headers.value('location'),
    );
  } finally {
    client.close(force: true);
  }
}

WebResult checked(WebResult r) {
  if (r.status >= 200 && r.status < 300) return r;
  throw CloudFailure(switch (r.status) {
    401 => 'auth',
    403 => 'permission',
    409 || 412 => 'conflict',
    429 => 'rate',
    507 => 'quota',
    _ => 'network',
  });
}

class RestCloud implements CloudFiles {
  RestCloud(this.provider, this.token, {this.send = sendHttps});
  final String provider, token;
  final Transport send;
  String? _root;
  static const _json = 'application/json; charset=utf-8',
      _binary = 'application/octet-stream';
  static const _graph = 'graph.microsoft.com', _google = 'www.googleapis.com';

  Future<WebResult> _call(
    String method,
    Uri uri, {
    Entry? json,
    List<int>? data,
    String? type,
    bool download = false,
    Map<String, String> extra = const {},
  }) async {
    final response = await send(method, uri, {
      'Authorization': 'Bearer $token',
      if (json != null || type != null) 'Content-Type': type ?? _json,
      ...extra,
    }, json != null ? utf8.encode(jsonEncode(json)) : data);
    if (provider == oneDrive &&
        download &&
        method == 'GET' &&
        response.status == 302 &&
        response.location != null) {
      // Graph returns a short-lived, pre-authorized file URL. No bearer token
      // or other original header may accompany this separate request.
      final target = Uri.parse(response.location!);
      if (target.scheme != 'https' ||
          target.userInfo.isNotEmpty ||
          target.host.isEmpty ||
          target.port != 443)
        throw const CloudFailure('invalid');
      return checked(await send('GET', target, {}, null));
    }
    return checked(response);
  }

  @override
  Future<List<RemoteFile>> list() async {
    final files = <RemoteFile>[];
    String? cursor;
    final visited = <String>{};
    if (provider == oneDrive) {
      final root = await _call(
        'GET',
        Uri.https(_graph, '/v1.0/me/drive/special/approot'),
      );
      _root = _fileId(root.json['id']);
    }
    int pages = 0;
    do {
      if (++pages > 100) throw const CloudFailure('size');
      late final Entry page;
      late final List<dynamic> children;
      switch (provider) {
        case dropbox:
          final method = cursor == null
              ? 'list_folder'
              : 'list_folder/continue';
          page = (await _call(
            'POST',
            Uri.https('api.dropboxapi.com', '/2/files/' + method),
            json: cursor == null
                ? {'path': '', 'recursive': false}
                : {'cursor': cursor},
          )).json;
          children = page['entries'] as List;
          cursor = page['has_more'] == true ? page['cursor'] as String : null;
        case drive:
          page = (await _call(
            'GET',
            Uri.https(_google, '/drive/v3/files', {
              'spaces': 'appDataFolder',
              'q': "trashed = false and 'appDataFolder' in parents",
              'fields': 'nextPageToken,incompleteSearch,files(id,name,size)',
              'pageSize': '100',
              if (cursor != null) 'pageToken': cursor,
            }),
          )).json;
          if (page['incompleteSearch'] == true)
            throw const CloudFailure('incomplete');
          children = page['files'] as List;
          cursor = page['nextPageToken'] as String?;
        case oneDrive:
          final url = cursor == null
              ? Uri.https(_graph, '/v1.0/me/drive/items/$_root/children')
              : Uri.parse(cursor);
          if (url.host != _graph ||
              url.scheme != 'https' ||
              url.userInfo.isNotEmpty ||
              url.port != 443)
            throw const CloudFailure('invalid');
          page = (await _call('GET', url)).json;
          children = page['value'] as List;
          cursor = page['@odata.nextLink'] as String?;
        default:
          throw const CloudFailure('invalid');
      }
      if (cursor != null && (cursor.isEmpty || !visited.add(cursor))) {
        throw const CloudFailure('incomplete');
      }
      for (final obj in children) {
        if (obj is! Entry || obj['name'] is! String)
          throw const CloudFailure('invalid');
        final name = obj['name'] as String;
        if (!_snapshotName.hasMatch(name)) continue;
        final id = _fileId(obj['id']);
        final size = int.tryParse(obj['size'].toString());
        final revision = obj['rev'] ?? obj['eTag'];
        if (size == null ||
            size < 0 ||
            revision != null && revision is! String) {
          throw const CloudFailure('invalid');
        }
        if (files.length >= 128) throw const CloudFailure('size');
        files.add(RemoteFile(name, id, size, revision));
      }
    } while (cursor != null);
    return files;
  }

  String _fileId(Object? id) {
    if (id is! String || id.isEmpty || id.contains('/') || id.contains('..')) {
      throw const CloudFailure('invalid');
    }
    return id;
  }

  @override
  Future<Uint8List> read(RemoteFile file) async {
    final id = file.id;
    final result = await switch (provider) {
      dropbox => _call(
        'POST',
        Uri.https('content.dropboxapi.com', '/2/files/download'),
        extra: {
          'Dropbox-API-Arg': jsonEncode({'path': id}),
        },
      ),
      drive => _call(
        'GET',
        Uri.https(_google, '/drive/v3/files/$id', {'alt': 'media'}),
      ),
      oneDrive => _call(
        'GET',
        Uri.https(_graph, '/v1.0/me/drive/items/$id/content'),
        download: true,
      ),
      _ => throw const CloudFailure('invalid'),
    };
    return result.bytes;
  }

  @override
  Future<void> write(String name, Uint8List bytes, RemoteFile? previous) async {
    if (!_snapshotName.hasMatch(name)) throw const CloudFailure('invalid');
    if (previous != null &&
        (previous.name != name ||
            provider != drive &&
                (previous.revision == null || previous.revision!.isEmpty))) {
      throw const CloudFailure('conflict');
    }
    switch (provider) {
      case dropbox:
        final mode = previous == null
            ? 'add'
            : {'.tag': 'update', 'update': previous.revision!};
        await _call(
          'POST',
          Uri.https('content.dropboxapi.com', '/2/files/upload'),
          data: bytes,
          type: _binary,
          extra: {
            'Dropbox-API-Arg': jsonEncode({
              'path': '/' + name,
              'mode': mode,
              'autorename': false,
              'strict_conflict': true,
            }),
          },
        );
      case drive:
        if (previous != null) {
          final id = previous.id;
          await _call(
            'PATCH',
            Uri.https(_google, '/upload/drive/v3/files/$id', {
              'uploadType': 'media',
            }),
            data: bytes,
            type: _binary,
          );
        } else {
          final boundary = newId();
          final meta = jsonEncode({
            'name': name,
            'parents': ['appDataFolder'],
          });
          final body = BytesBuilder(copy: false)
            ..add(
              utf8.encode(
                '--$boundary\r\nContent-Type: $_json\r\n\r\n$meta\r\n--$boundary\r\nContent-Type: $_binary\r\n\r\n',
              ),
            )
            ..add(bytes)
            ..add(utf8.encode('\r\n--$boundary--\r\n'));
          await _call(
            'POST',
            Uri.https(_google, '/upload/drive/v3/files', {
              'uploadType': 'multipart',
            }),
            data: body.takeBytes(),
            type: 'multipart/related; boundary=$boundary',
          );
        }
      case oneDrive:
        final path = previous == null ? '$_root:/$name:' : previous.id;
        await _call(
          'PUT',
          Uri.https(
            _graph,
            '/v1.0/me/drive/items/$path/content',
            previous == null
                ? {'@microsoft.graph.conflictBehavior': 'fail'}
                : null,
          ),
          data: bytes,
          type: _binary,
          extra: {
            if (previous?.revision != null) 'If-Match': previous!.revision!,
          },
        );
      default:
        throw const CloudFailure('invalid');
    }
  }
}

// go-mega owns MEGA authentication, encryption, and file integrity checks.
// C strings are allocated with malloc on both sides of this synchronous ABI.
Entry _megaNative(Entry args) {
  const testLibrary = String.fromEnvironment('FOLIO_MEGA_LIB');
  final lib = DynamicLibrary.open(
    testLibrary.isNotEmpty
        ? testLibrary
        : Platform.isAndroid
        ? 'libfolio_mega.so'
        : File(Platform.resolvedExecutable).parent.path +
              '/lib/libfolio_mega.so',
  );
  final call = lib
      .lookupFunction<
        Pointer<Utf8> Function(Pointer<Utf8>),
        Pointer<Utf8> Function(Pointer<Utf8>)
      >('folio_mega_call');
  final input = jsonEncode(args).toNativeUtf8();
  try {
    final output = call(input);
    if (output == nullptr) throw const CloudFailure('invalid');
    try {
      final result = jsonDecode(output.toDartString()) as Entry;
      if (result['Error'] != '') throw CloudFailure(result['Error']);
      return result;
    } finally {
      malloc.free(output);
    }
  } finally {
    malloc.free(input);
  }
}

Future<Entry> megaCall(Entry args) => Isolate.run(() => _megaNative(args));

class MegaCloud implements CloudFiles {
  MegaCloud(this.credentials, {this.invoke = megaCall});
  final Future<Entry> Function(Entry) invoke;
  final Entry credentials;
  @override
  Future<List<RemoteFile>> list() async {
    try {
      final response = await invoke({'Op': 'list', ...credentials});
      if (response['Files'] is! List) throw const CloudFailure('invalid');
      return [
        for (final item in response['Files'])
          RemoteFile(item['Name'], item['ID'], item['Size']),
      ];
    } finally {
      credentials.clear();
    }
  }

  @override
  Future<Uint8List> read(RemoteFile file) async {
    final r = await invoke({'Op': 'read', 'ID': file.id});
    final data = r['Data'];
    if (data is! String) throw const CloudFailure('invalid');
    try {
      return base64Decode(data);
    } on FormatException {
      throw const CloudFailure('invalid');
    }
  }

  @override
  Future<void> write(String name, Uint8List bytes, RemoteFile? previous) async {
    await invoke({'Op': 'write', 'Name': name, 'Data': base64Encode(bytes)});
  }
}
