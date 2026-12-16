import 'dart:async';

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
  Future<void> _queue = Future.value();
  bool _needsSave = false;
  bool get dirty => _needsSave;
  bool get pt => prefs['lang'] != 'en';
  String get theme => prefs['theme'] ?? 'light';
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
  Future<void> load() async {
    final data = await backend('load', {});
    prefs = Map<String, dynamic>.from(data['preferences'] ?? {});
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
    final rows = List<Entry>.from(data['items']);
    items = rows.where((r) => r['deleted'] != true).toList();
    _deletions = rows.where((r) => r['deleted'] == true).toList();
    _dirty.clear();
  }

  void ensureSelection() {
    final visible = books.expand((b) => notes(b['id']));
    if (visible.any((r) => r['id'] == selected)) return;
    selected = visible.firstOrNull?['id'] ?? '';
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
    await save();
    await _enqueue(() async {
      final removed = items
          .where((r) => r['id'] == row['id'] || r['book'] == row['id'])
          .toList();
      final markers = removed.map((r) => deletion(r)).toList();
      final keep = items.where((r) => !removed.contains(r)).toList();
      final response = await backend('save', {
        'version': version,
        'items': [...keep, ..._deletions, ...markers],
      });
      version = response['version'];
      items = keep;
      _deletions.addAll(markers);
      ensureSelection();
    });
  }

  Entry add(String title, String parent, String body, {String? id}) {
    final row = <String, dynamic>{
      'id': id ?? newId(),
      'rev': id ?? newId(),
      'book': parent,
      'title': title,
      'body': body,
      'past': <String>[],
    };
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
    if (prefs[key] == value) return;
    prefs[key] = value;
    await _enqueue(() async {
      await backend('preference', {'key': key, 'value': value});
    });
  }

  Future<void> _enqueue(Future<void> Function() job) {
    final result = _queue.then((_) => job());
    _queue = result.catchError((Object _) {});
    return result;
  }

  Future<void> save() => _enqueue(() async {
    if (!_needsSave) return;
    _needsSave = false;
    _dirty.clear();
    try {
      // Freeze revisions before the first asynchronous boundary.
      final snapshot = items
          .map((r) => {...r, 'past': List.of(r['past'])})
          .toList();
      final response = await backend('save', {
        'items': [...snapshot, ..._deletions],
        'version': version,
      });
      version = response['version'];
    } catch (_) {
      _needsSave = true;
      rethrow;
    }
  });
  Future<bool> sync(String route, Entry parameters) async {
    await save();
    final data = await backend(route, {...parameters, 'version': version});
    _replace(data);
    ensureSelection();
    await save();
    return data['ackLost'] != true;
  }

  Entry importMarkdown(String name, String content) {
    final raw = content.replaceAll('\r\n', '\n');
    final match = RegExp(r'^# ([^\n]*)(?:\n\n?|$)').firstMatch(raw);
    return add(
      match?.group(1) ?? name.replaceFirst(RegExp(r'\.[^.]+$'), ''),
      book['id'],
      raw.substring(match?.end ?? 0),
    );
  }
}
