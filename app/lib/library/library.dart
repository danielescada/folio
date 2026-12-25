import 'dart:async';
import 'dart:convert';

import 'package:characters/characters.dart';

import 'platform.dart';
import 'records.dart';
export 'records.dart' show Entry, newId, limit;
import 'example.dart';

typedef Backend = Future<dynamic> Function(String method, Entry args);
const pageModels = {'A4': 450, 'A5': 300, '14 × 21 cm': 250, 'Manuscrito': 275};

class Library {
  Library([this.backend = request]);
  final Backend backend;
  List<Entry> items = [];
  List<Entry> _deletions = [];
  Entry prefs = {};
  String version = '', selected = '';
  final _dirty = <String>{};
  final _unsavedPreferences = <String>{};
  Future<void> _queue = Future.value();
  bool _needsSave = false;
  bool mirrorPending = false;
  bool invalidPreferences = false;
  int newConflicts = 0;
  bool get dirty => _needsSave;
  bool get pt => prefs['lang'] != 'en';
  String get theme => switch (prefs['theme']) {
    'dark' => 'dark',
    'oled' => 'oled',
    _ => 'light',
  };
  String get model =>
      pageModels.containsKey(prefs['model']) ? prefs['model'] : 'A4';
  String t(String p, String e) => pt ? p : e;

  bool get hasNote => selected.isNotEmpty;
  Entry? get current => hasNote ? note : null;
  Entry get note => items.firstWhere((e) => e['id'] == selected);
  Entry get book {
    if (!hasNote) return books.first;
    final parent = note['book'];
    return items.firstWhere((e) => e['id'] == parent);
  }

  Iterable<Entry> get books => notes('root');
  Iterable<Entry> get archived => items.where((e) => e['archived'] == true);
  Iterable<Entry> notes(String parent) =>
      items.where((e) => e['book'] == parent && e['archived'] != true);
  String title(Entry row) =>
      row['title'].isEmpty ? t('Sem título', 'Untitled') : row['title'];
  String markdown(Entry row) => "# ${row['title']}\n\n${row['body']}";

  String exportName(Entry row) {
    final name = title(row)
        .replaceAll(RegExp(r'[\x00-\x1f\\/:*?"<>|]'), '-')
        .replaceFirst(RegExp(r'\.md$', caseSensitive: false), '')
        .trim();
    final safe = StringBuffer();
    var bytes = 0;
    for (final cluster in name.characters) {
      bytes += utf8.encode(cluster).length;
      if (bytes > 240) break;
      safe.write(cluster);
    }
    return (safe.isEmpty ? t('Sem título', 'Untitled') : safe.toString()) +
        '.md';
  }

  Future<void> load() async {
    final data = await backend('load', {});
    _unsavedPreferences.clear();
    invalidPreferences = data['invalidPreferences'] == true;
    prefs = Map<String, dynamic>.from(data['preferences'] ?? {})
      ..removeWhere((_, value) => value is! String);
    selected = prefs['note'] ?? '';
    _replace(data);
    if (version.isEmpty && items.isEmpty && _deletions.isEmpty) {
      final seeds = [
        ('Onde o rio termina', 'root', ''),
        (
          'Prólogo',
          'example-0',
          'No verão em que o rio mudou de curso, a vila perdeu três ruas e ganhou uma ilha.',
        ),
        ('A casa da margem', 'example-0', exampleText),
        ('O outro lado', 'example-0', ''),
        ('Cartas de agosto', 'example-0', ''),
        ('O último verão', 'example-0', ''),
        ('Caderno de contos', 'root', ''),
      ];
      for (final (i, entry) in seeds.indexed) {
        add(entry.$1, entry.$2, entry.$3, id: 'example-$i');
      }
      selected = 'example-2';
    }
    ensureSelection();
    await save();
  }

  void _replace(Entry data) {
    version = data['version'];
    mirrorPending = data['mirrorPending'] == true;
    final rows = List<Entry>.from(data['items']);
    items = rows.where((r) => r['deleted'] != true).toList();
    _deletions = rows.where((r) => r['deleted'] == true).toList();
    _dirty.clear();
  }

  void ensureSelection() {
    final firstByBook = <String, String>{};
    final visibleBooks = {for (final book in books) book['id']};
    for (final row in items) {
      if (row['archived'] == true || !visibleBooks.contains(row['book']))
        continue;
      if (row['id'] == selected) return;
      firstByBook.putIfAbsent(row['book'], () => row['id']);
    }
    selected =
        visibleBooks.map((id) => firstByBook[id]).nonNulls.firstOrNull ?? '';
  }

  void restore(Entry row) {
    change(row, 'archived', false);
    if (row['book'] == 'root') {
      selected = notes(row['id']).firstOrNull?['id'] ?? selected;
    } else {
      final parent = items.firstWhere((b) => b['id'] == row['book']);
      if (parent['archived'] == true) change(parent, 'archived', false);
      selected = row['id'];
    }
    ensureSelection();
  }

  Future<void> deleteArchived(Entry row) async {
    if (row['archived'] != true || !items.contains(row)) {
      throw StateError('Only archived items can be deleted');
    }
    await _enqueue(() async {
      await _flush();
      if (row['archived'] != true || !items.contains(row)) {
        throw StateError('The archived item changed');
      }
      final removed = items
          .where((r) => r['id'] == row['id'] || r['book'] == row['id'])
          .toList();
      final markers = removed.map((r) => deletion(r)).toList();
      final keep = items.where((r) => !removed.contains(r));
      final response = await backend('save', {
        'version': version,
        'items': [..._snapshot(keep), ..._deletions, ...markers],
      });
      version = response['version'];
      mirrorPending = response['mirrorPending'] == true;
      items.removeWhere(removed.contains);
      _deletions.addAll(markers);
      ensureSelection();
    });
  }

  Entry _newRow(String title, String parent, String body, {String? id}) =>
      <String, dynamic>{
        'id': id ?? newId(),
        'rev': id ?? newId(),
        'book': parent,
        'title': title,
        'body': body,
        'past': <String>[],
      };
  Entry add(String title, String parent, String body, {String? id}) {
    final row = _newRow(title, parent, body, id: id);
    items.add(row);
    _needsSave = true;
    return row;
  }

  void change(Entry row, String key, dynamic value) {
    if (row[key] == value) return;
    if (_dirty.add(row['id'])) {
      row['past'].add(row['rev']);
      row['rev'] = newId();
    }
    row[key] = value;
    _needsSave = true;
  }

  Future<void> prefer(String key, String value) async {
    if (prefs[key] == value && !_unsavedPreferences.contains(key)) return;
    prefs[key] = value;
    await _enqueue(() async {
      try {
        await backend('preference', {'key': key, 'value': value});
        _unsavedPreferences.remove(key);
      } catch (_) {
        _unsavedPreferences.add(key);
        rethrow;
      }
    });
  }

  Future<T> _enqueue<T>(Future<T> Function() job) {
    final result = _queue.then((_) => job());
    _queue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  // Freeze revisions before the first asynchronous boundary.
  List<Entry> _snapshot(Iterable<Entry> rows) => [
    for (final row in rows) {...row, 'past': List.of(row['past'])},
  ];

  Future<void> save() => _enqueue(_flush);

  Future<void> _flush() async {
    if (!_needsSave) return;
    _needsSave = false;
    _dirty.clear();
    try {
      final response = await backend('save', {
        'items': [..._snapshot(items), ..._deletions],
        'version': version,
      });
      version = response['version'];
      mirrorPending = response['mirrorPending'] == true;
    } catch (_) {
      _needsSave = true;
      rethrow;
    }
  }

  // Run network I/O outside the save queue. Only apply a remote snapshot
  // against the revision it was based on, never across a new local edit.
  Future<bool> sync(
    String route,
    Entry parameters, {
    String? expectedVersion,
  }) => _enqueue(() async {
    if (expectedVersion != null && (dirty || expectedVersion != version))
      return false;
    await _flush();
    final known = {for (final row in items) row['id']};
    final data = await backend(route, {...parameters, 'version': version});
    // A late IME edit or a lifecycle save may arrive while the radio or
    // cloud is busy. Apply it on top of the committed remote snapshot.
    final lateEdit = dirty;
    _replace(
      lateEdit
          ? <String, dynamic>{
              ...data,
              'items': mergeRows(List<Entry>.from(data['items']), [
                ...items,
                ..._deletions,
              ]),
            }
          : data,
    );
    ensureSelection();
    newConflicts = items
        .where(
          (row) =>
              (row['id'] as String).startsWith('c-') &&
              !known.contains(row['id']),
        )
        .length;
    await _flush();
    return data['ackLost'] != true && !lateEdit;
  });

  Entry importMarkdown(String name, String content, {String? bookId}) {
    final parent = bookId ?? book['id'];
    if (!books.any((row) => row['id'] == parent))
      throw StateError('Missing book');
    if (content.contains('\x00'))
      throw const FormatException('Binary document');
    final raw = content
        .replaceFirst(RegExp(r'^\uFEFF'), '')
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n');
    final match = RegExp(r'^# ([^\n]*)(?:\n\n?|$)').firstMatch(raw);
    final row = _newRow(
      match?.group(1) ?? name.replaceFirst(RegExp(r'\.[^.]+$'), ''),
      parent,
      raw.substring(match?.end ?? 0),
    );
    // A valid 16 MiB file may overflow the library once added to the other
    // books. Do not put the editor in an unsavable state on import.
    encodeDocument({
      'version': newId(),
      'items': [...items, ..._deletions, row],
    });
    items.add(row);
    _needsSave = true;
    return row;
  }
}
