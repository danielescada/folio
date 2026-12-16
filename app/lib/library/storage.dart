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

  Future<dynamic> call(String method, Entry args) =>
      Isolate.run(() => _call(method, args));

  File _file(String name) => File('${home.path}/$name');

  dynamic _read(File file) {
    if (FileSystemEntity.typeSync(file.path, followLinks: false) !=
            FileSystemEntityType.file ||
        file.lengthSync() > limit)
      throw FormatException(file.path);
    return jsonDecode(file.readAsStringSync());
  }

  void _write(File target, Uint8List bytes) {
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

  void _private(String path, int mode) {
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

  void _ensure(Directory dir) {
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
      if (Platform.isLinux) _private(dir.path, 448); // 0700
    }
  }

  Entry _load() {
    final file = _file('library.json');
    if (!file.existsSync()) return {'version': '', 'items': <Entry>[]};
    final state = _read(file) as Entry;
    if (state['version'] is! String)
      throw const FormatException('Library version');
    state['items'] = checkedRows(state['items']);
    return state;
  }

  Entry _preferences() {
    final settings = _file('settings.json');
    return settings.existsSync() ? _read(settings) as Entry : {...legacyPrefs};
  }

  void _markdown(List<Entry> rows) {
    if (FileSystemEntity.isLinkSync(_file('Markdown').path)) {
      throw const FileSystemException('Symbolic link', 'Markdown');
    }
    for (final row in rows) {
      if (row['book'] == 'root') continue;
      final file = _file('Markdown/${row['book']}/${row['id']}.md');
      if (FileSystemEntity.isLinkSync(file.parent.path)) {
        throw FileSystemException('Symbolic link', file.parent.path);
      }
      if (row['deleted'] == true) {
        if (FileSystemEntity.typeSync(file.path, followLinks: false) ==
            FileSystemEntityType.file) {
          file.deleteSync();
        }
        continue;
      }
      _ensure(file.parent);
      final text = '# ${row['title']}\n\n${row['body']}';
      if (!file.existsSync() || file.readAsStringSync() != text)
        _write(file, utf8.encode(text));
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
        final prefs = _preferences()..[args['key']] = args['value'];
        _write(_file('settings.json'), encodeDocument(prefs));
        return true;
      }
      final state = _load();
      if (method == 'cloudState') return {...state, 'device': _device()};
      if (method == 'load') return {...state, 'preferences': _preferences()};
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
      if (mirror) _markdown(rows);
      _write(_file('library.json'), data);
      return method == 'save' ? {'version': next['version']} : next;
    } finally {
      lock.closeSync();
    }
  }
}
