import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'records.dart';
import '../sync/wire.dart';
import 'storage.dart';
import '../sync/linux_bluetooth.dart';
import '../sync/cloud.dart';

const _system = MethodChannel('org.folio.writer/storage');
const _files = MethodChannel('org.folio.writer/files');

Future<LocalStore> _initialize() async {
  if (Platform.isAndroid) {
    final info = await _system.invokeMapMethod<String, dynamic>('home');
    return LocalStore(
      Directory(info!['path']),
      mirror: false,
      legacyPrefs: Map<String, dynamic>.from(info['preferences']),
    );
  }
  final env = Platform.environment;
  return LocalStore(
    Directory(env['FOLIO_HOME'] ?? env['HOME']! + '/.local/share/folio'),
  );
}

LocalStore? _storage;

Future<dynamic> request(String method, Entry args) async {
  if (method == 'open' || method == 'export' || method == 'directory')
    return _file(method, args);
  if (method == 'paired') {
    return Platform.isAndroid
        ? await _system.invokeMapMethod<String, String>('paired')
        : await linuxPaired();
  }
  // Cache only a successful lookup. Retry must ask Android for its private
  // directory again if the platform channel failed on startup.
  final store = _storage ??= await _initialize();
  if (method != 'bluetooth' && method != 'cloud')
    return store.call(method, args);
  final snapshot = await store.call(
    method == 'cloud' ? 'cloudState' : 'load',
    {},
  );
  if (args['version'] != snapshot['version'])
    throw StateError('Library changed');
  final rows = snapshot['items'] as List<Entry>;
  Future<Entry> commit(List<Entry> merged) async => await store.call(
    'received',
    {'version': snapshot['version'], 'items': merged},
  );
  if (method == 'cloud') {
    final merged = await exchangeCloud(
      args['remote'] as CloudFiles,
      rows,
      snapshot['device'],
      requirePrevious: args['requirePrevious'] == true,
    );
    return commit(merged);
  }
  if (!Platform.isAndroid) return commit(await linuxSync(rows, args));
  final wait = args['wait'] as PeerWait?;
  wait?.check();
  wait?.cancelled.then((_) async {
    try {
      await _system.invokeMethod<void>('cancelAccept');
    } on PlatformException {
      // The activity may already be shutting down.
    }
  });
  final link = _AndroidLink();
  try {
    try {
      await _system.invokeMethod<void>('accept', {
        'address': args['address'],
        'uuid': serviceId,
      });
    } on PlatformException {
      wait?.check();
      rethrow;
    }
    wait?.connected();
    return await androidExchange(link, rows, commit);
  } finally {
    await link.close();
  }
}

Future<dynamic> _file(String method, Entry args) async {
  if (Platform.isAndroid) {
    if (method == 'export') {
      return _system.invokeMethod<bool>('export', {
        'name': args['name'],
        'bytes': args['bytes'] ?? utf8.encode(args['text']),
        'mime': args['mime'] ?? 'text/markdown',
      });
    }
    final Map<String, dynamic>? data;
    try {
      data = await _system.invokeMapMethod<String, dynamic>('open', limit);
    } on PlatformException catch (error) {
      if (error.code == 'size') throw const FormatException('16 MiB');
      rethrow;
    }
    return data == null
        ? null
        : {'name': data['name'], 'text': utf8.decode(data['bytes'])};
  }
  final path = await _files.invokeMethod<String>(
    method == 'directory' ? 'folder' : method,
    args['name'] ?? '',
  );
  if (path == null || method == 'directory') return path;
  final file = File(path);
  if (method == 'export') {
    await LocalStore.exportBytes(
      path,
      args['bytes'] ?? utf8.encode(args['text']),
    );
    return true;
  }
  if (await FileSystemEntity.type(file.path) != FileSystemEntityType.file) {
    throw FileSystemException('Invalid document', file.path);
  }
  if (await file.length() > limit) throw const FormatException('16 MiB');
  return {
    'name': file.uri.pathSegments.last,
    'text': utf8.decode(await file.readAsBytes()),
  };
}

class _AndroidLink implements Link {
  @override
  Future<Uint8List> read(int maximum) async =>
      (await _system.invokeMethod<Uint8List>('read', maximum))!;
  @override
  Future<void> write(Uint8List bytes) =>
      _system.invokeMethod<void>('write', bytes);
  @override
  Future<void> close() => _system.invokeMethod<void>('close');
}
