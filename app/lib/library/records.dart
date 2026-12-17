import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

typedef Entry = Map<String, dynamic>;
const limit = 16 * 1024 * 1024;
final _random = Random.secure();
String newId() => List.generate(
  16,
  (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
).join();

Uint8List encodeDocument(Object data) {
  final bytes = utf8.encode(jsonEncode(data));
  if (bytes.length > limit) throw const FormatException('16 MiB');
  return bytes;
}

final _id = RegExp(r'^[a-zA-Z0-9-]{1,80}$');
bool validId(Object? value) => value is String && _id.hasMatch(value);

// A deletion carries only identity and revision metadata. It always takes
// precedence, including over edits made offline before the next exchange.
Entry deletion(Entry row, [Entry? peer]) {
  final revisions = <String>{
    ...List<String>.from(row['past']),
    row['rev'],
    if (peer != null) ...[...List<String>.from(peer['past']), peer['rev']],
  };
  final markers =
      [row, if (peer != null) peer]
          .where((r) => r['deleted'] == true)
          .map((r) => r['rev'] as String)
          .toList()
        ..sort();
  final rev = markers.firstOrNull ?? newId();
  revisions.remove(rev);
  return {
    'id': row['id'],
    'book': row['book'],
    'rev': rev,
    'past': revisions.toList()..sort(),
    'deleted': true,
    'archived': true,
    'title': '',
    'body': '',
  };
}

List<Entry> checkedRows(Object? data) {
  if (data is! List) throw const FormatException('Library');
  final ids = <String>{}, books = <String>{};
  final rows = <Entry>[];
  for (final r in data) {
    if (r is! Entry ||
        !validId(r['id']) ||
        !validId(r['book']) ||
        !validId(r['rev']) ||
        r['id'] == 'root' ||
        !ids.add(r['id']) ||
        r['title'] is! String ||
        r['body'] is! String ||
        r['past'] is! List ||
        !(r['past'] as List).every(validId) ||
        (r['past'] as List).contains(r['rev']) ||
        (r.containsKey('deleted') && r['deleted'] is! bool) ||
        (r.containsKey('archived') && r['archived'] is! bool)) {
      throw const FormatException('Invalid record');
    }
    if (r['book'] == 'root') books.add(r['id']);
    rows.add(r);
  }
  if (rows.any((r) => r['book'] != 'root' && !books.contains(r['book']))) {
    throw const FormatException('Missing book');
  }
  final removedBooks = rows
      .where((r) => r['book'] == 'root' && r['deleted'] == true)
      .map((r) => r['id'])
      .toSet();
  // A stale device may have created a new child while the book was deleted.
  return [
    for (final r in rows)
      if (r['deleted'] == true || removedBooks.contains(r['book']))
        deletion(r)
      else
        r,
  ];
}

// Keep the same deterministic ordering and conflict ids as Fólio 0.4.
List<Entry> mergeRows(List<Entry> local, List<Entry> remote) {
  final index = {for (final row in local) row['id'] as String: row};
  for (final incoming in checkedRows(remote)) {
    final id = incoming['id'] as String;
    final old = index[id];
    if (old == null) {
      index[id] = incoming;
      continue;
    }
    if (old['book'] != incoming['book']) {
      throw const FormatException('Inconsistent book');
    }
    if (old['deleted'] == true || incoming['deleted'] == true) {
      index[id] = deletion(old, incoming);
      continue;
    }
    final newer = incoming['past'].contains(old['rev']);
    final older = old['past'].contains(incoming['rev']);
    if (newer && older) throw const FormatException('Revision cycle');
    // A previously merged conflict may only be known to one side. Carry
    // its history forward even when a newer revision wins outright.
    final history = <String>{
      ...List<String>.from(old['past']),
      ...List<String>.from(incoming['past']),
    };
    if (newer || older) {
      index[id] = {
        ...(newer ? incoming : old),
        'past': history.toList()..sort(),
      };
      continue;
    }
    final order = (old['rev'] as String).compareTo(incoming['rev']);
    if (order == 0 &&
        (old['title'] != incoming['title'] ||
            old['body'] != incoming['body'] ||
            (old['archived'] == true) != (incoming['archived'] == true))) {
      throw const FormatException('Inconsistent revision');
    }
    final (winner, other) = order <= 0 ? (old, incoming) : (incoming, old);
    if (order != 0) {
      final copy = 'c-' + (other['rev'] as String);
      index.putIfAbsent(
        copy,
        () => {
          ...other,
          'id': copy,
          'title': other['title'] + ' (2)',
          'archived': false,
        },
      );
      history.add(other['rev']);
    }
    index[id] = {...winner, 'past': history.toList()..sort()};
  }
  return checkedRows(index.values.toList());
}
