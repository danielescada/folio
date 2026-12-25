import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'records.dart';

// All disk work, JSON conversion and validation run outside the UI isolate.
class LocalStore {
  LocalStore(this.home, {this.mirror = true, this.legacyPrefs = const {}});
  final Directory home;
  final bool mirror;
  final Entry legacyPrefs;

  // Linux file locks coordinate processes, not concurrent workers started
  // by the same process. Keep the read/check/replace transaction together.
  static Future<void> _pending = Future.value();
  Future<dynamic> call(String method, Entry args) {
    final result = _pending.then((_) => _run(method, args));
    _pending = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<dynamic> _run(String method, Entry args) =>
      Isolate.run(() => _call(method, args));

  File _file(String name) => File('${home.path}/$name');

  dynamic _read(File file) {
    if (FileSystemEntity.typeSync(file.path, followLinks: false) !=
            FileSystemEntityType.file ||
        file.lengthSync() > limit)
      throw FormatException(file.path);
    return jsonDecode(utf8.decode(file.readAsBytesSync()));
  }

  static void _write(File target, Uint8List bytes) {
    final temp = File('${target.parent.path}/.${newId()}');
    temp.createSync(exclusive: true);
    try {
      // Keep autosaves private even if the shell has a permissive umask.
      if (Platform.isLinux) _private(temp.path, 384); // 0600
      temp.writeAsBytesSync(bytes, flush: true);
      temp.renameSync(target.path);
    } finally {
      if (temp.existsSync()) temp.deleteSync();
    }
  }

  static void _private(String path, int mode) {
    final chmod = DynamicLibrary.process()
        .lookupFunction<
          Int32 Function(Pointer<Utf8>, Uint32),
          int Function(Pointer<Utf8>, int)
        >('chmod');
    using((arena) {
      if (chmod(path.toNativeUtf8(allocator: arena), mode) != 0)
        throw FileSystemException('chmod', path);
    });
  }

  static Future<void> exportMarkdown(String path, String text) =>
      exportBytes(path, utf8.encode(text));
  static Future<void> exportBytes(String path, Uint8List bytes) =>
      Isolate.run(() {
        final type = FileSystemEntity.typeSync(path, followLinks: false);
        if (type != FileSystemEntityType.file &&
            type != FileSystemEntityType.notFound) {
          throw FileSystemException('Invalid export path', path);
        }
        // Leave the previous export intact until the new file is flushed.
        _write(File(path), bytes);
      });

  void _ensure(Directory dir) {
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
      if (Platform.isLinux) _private(dir.path, 448); // 0700
    }
  }

  Entry _load() {
    final file = _file('library.json');
    if (FileSystemEntity.typeSync(file.path, followLinks: false) ==
        FileSystemEntityType.notFound) {
      return {'version': '', 'items': <Entry>[]};
    }
    final state = _read(file);
    if (state is! Entry || state['version'] is! String)
      throw const FormatException('Library version');
    state['items'] = checkedRows(state['items']);
    return state;
  }

  (Entry, bool) _preferences({bool writing = false}) {
    final settings = _file('settings.json');
    final kind = FileSystemEntity.typeSync(settings.path, followLinks: false);
    if (kind == FileSystemEntityType.notFound) return ({...legacyPrefs}, false);
    try {
      final value = _read(settings);
      if (value is Entry) return (value, false);
    } on FormatException {
      // Bad settings must not prevent opening a healthy manuscript.
    } on FileSystemException {
      if (writing) rethrow;
    }
    if (writing) {
      if (kind != FileSystemEntityType.file || settings.lengthSync() > limit) {
        throw const FormatException('Invalid settings file');
      }
      _write(
        _file('settings.invalid-${newId()}.json'),
        settings.readAsBytesSync(),
      );
    }
    return ({...legacyPrefs}, true);
  }

  void _mirrorNote(Entry row, Entry? prior) {
    final file = _file('Markdown/${row['book']}/${row['id']}.md');
    if (FileSystemEntity.isLinkSync(file.parent.path)) {
      throw FileSystemException('Symbolic link', file.parent.path);
    }
    final type = FileSystemEntity.typeSync(file.path, followLinks: false);
    if (type != FileSystemEntityType.file &&
        type != FileSystemEntityType.notFound) {
      throw FileSystemException('Invalid Markdown path', file.path);
    }
    if (row['deleted'] == true) {
      if (type == FileSystemEntityType.file) file.deleteSync();
      return;
    }
    if (type == FileSystemEntityType.file &&
        prior?['title'] == row['title'] &&
        prior?['body'] == row['body'])
      return;
    _ensure(file.parent);
    final text = '# ${row['title']}\n\n${row['body']}';
    _write(file, utf8.encode(text));
  }

  // library.json is authoritative. If the process exits between its rename
  // and the last mirror write, the next launch rebuilds the generated files.
  bool _finishMirror(List<Entry> rows, List<Entry> previous) {
    try {
      if (FileSystemEntity.isLinkSync(_file('Markdown').path)) return false;
      final old = {for (final row in previous) row['id']: row};
      var complete = true;
      for (final row in rows) {
        if (row['book'] == 'root') continue;
        try {
          _mirrorNote(row, old[row['id']]);
        } on FileSystemException {
          // One inaccessible note must not prevent unrelated updates or
          // the removal of other notes marked for permanent deletion.
          complete = false;
        }
      }
      if (!complete) return false;
      _file('markdown.pending').deleteSync();
      return true;
    } on FileSystemException {
      return false;
    }
  }

  String _device() {
    final file = _file('device');
    if (!file.existsSync()) _write(file, utf8.encode(newId()));
    final id = file.readAsStringSync();
    if (!validId(id)) throw const FormatException('Device');
    return id;
  }

  List<Entry> _folder(String path, List<Entry> local) {
    final base = Directory(path);
    if (!base.isAbsolute || !base.existsSync())
      throw FileSystemException('Folder', path);
    final folder = Directory('$path/Folio-v1');
    if (FileSystemEntity.isLinkSync(folder.path))
      throw FileSystemException('Symbolic link', folder.path);
    _ensure(folder);
    final snapshots =
        folder
            .listSync(followLinks: false)
            .where((f) => f.path.endsWith('.folio'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    for (final snapshot in snapshots) {
      if (snapshot is! File) throw FormatException(snapshot.path);
      local = mergeRows(local, checkedRows(_read(snapshot)));
    }
    return local;
  }

  dynamic _call(String method, Entry args) {
    _ensure(home);
    final lock = _file('storage.lock').openSync(mode: FileMode.append);
    try {
      lock.lockSync(FileLock.blockingExclusive);
      if (method == 'preference') {
        final (prefs, _) = _preferences(writing: true);
        prefs[args['key']] = args['value'];
        _write(_file('settings.json'), encodeDocument(prefs));
        return true;
      }
      final state = _load();
      if (method == 'backup') return encodeDocument(state);
      if (method == 'cloudState') return {...state, 'device': _device()};
      final marker = _file('markdown.pending');
      final retry = mirror && marker.existsSync();
      if (method == 'load') {
        final (prefs, invalid) = _preferences();
        return {
          ...state,
          'preferences': prefs,
          if (invalid) 'invalidPreferences': true,
          if (retry && !_finishMirror(state['items'], const []))
            'mirrorPending': true,
        };
      }
      if (args['version'] != state['version']) {
        throw StateError(
          'Outra janela alterou a biblioteca / Library changed in another window',
        );
      }
      final rows = switch (method) {
        'save' || 'received' => checkedRows(args['items']),
        'folder' => _folder(args['folder'], state['items']),
        _ => throw UnsupportedError(method),
      };
      final next = {'version': newId(), 'items': rows};
      final data = encodeDocument(next);
      if (method == 'folder') {
        final id = _device();
        _write(
          File('${args['folder']}/Folio-v1/$id.folio'),
          encodeDocument(rows),
        );
      }
      if (mirror && !retry) _write(marker, Uint8List(0));
      _write(_file('library.json'), data);
      return {
        'version': next['version'],
        if (method != 'save') 'items': rows,
        if (mirror && !_finishMirror(rows, retry ? const [] : state['items']))
          'mirrorPending': true,
      };
    } finally {
      lock.closeSync();
    }
  }
}
