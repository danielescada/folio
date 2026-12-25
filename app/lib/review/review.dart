import 'dart:async';
import 'dart:isolate';

import 'package:flutter/services.dart';

import 'vocabulary.dart';
import '../library/library.dart';
import 'reading.dart';
import 'udpipe.dart';
export 'reading.dart';

part 'classes.dart';
part 'cliches.dart';
part 'grammar.dart';
part 'issues.dart';
part 'pronouns.dart';
part 'syntax.dart';

final _lex = vocabulary
    .map((language) => language.map(_list).toList())
    .toList();
final _common = [
  _list(
    'que uma umas uns com por para pelo pela pelos pelas das dos aos nas nos seus suas não como mas então quando porque ainda muito mais menos também isso isto esse essa era eram foi foram ser ter tem têm tinha havia há está estão estava aquele aquela qual até mesmo mesma pode ele ela eles elas sua seu meu minha nós você vocês',
  ),
  _list(
    "the and for with was were are that this these those from but not what when where who how why then than have has had its she her him his they them their you your our can could did would will just there here into out one all it's i'm he's she's",
  ),
];

enum Issue { cliche, filler, passive, loose, misused, illusion, svo }

enum LengthFilter { long, short, longest, shortest, equal, rhythm }

class Finding {
  final String word;
  final int tone;
  final String? note, label;
  final List<TextRange> ranges = [];
  List<String> suggestions;
  int cursor = 0;
  Finding(
    this.word, {
    this.tone = 0,
    this.note,
    this.label,
    this.suggestions = const [],
  });
  TextRange next() => ranges[cursor++ % ranges.length];
}

void _collect(
  Map<Object, Finding> groups,
  String word,
  TextRange range, {
  int tone = 0,
}) {
  final ranges = groups.putIfAbsent((
    tone,
    word,
  ), () => Finding(word, tone: tone)).ranges;
  // A contraction may have two syntactic tokens at one surface position.
  if (ranges.isEmpty || ranges.last != range) ranges.add(range);
}

List<Finding> _byFrequency(Iterable<Finding> findings) =>
    findings.toList()..sort((a, b) {
      final count = b.ranges.length.compareTo(a.ranges.length);
      if (count != 0) return count;
      final first = a.ranges.first.start.compareTo(b.ranges.first.start);
      return first != 0 ? first : a.tone.compareTo(b.tone);
    });

const longNoteThreshold = 12000;

Future<String> _proseInBackground(String text) =>
    Isolate.run(() => proseText(text));

Future<List<Finding>> analyzeText(
  String text,
  int tool,
  int part,
  Library db, {
  Set<WordClass>? classes,
  void Function()? onParserError,
  bool Function()? isCurrent,
}) async {
  final original = text;
  if (isCurrent?.call() == false) return [];
  text = original.length >= longNoteThreshold
      ? await _proseInBackground(original)
      : proseText(original);
  if (isCurrent?.call() == false) return [];
  final pt = db.reviewPt;
  final groupForms = tool == 1 && db.prefs['groupForms'] == 'yes';
  final useModel =
      tool == 0 ||
      groupForms ||
      tool == 2 ||
      tool == 4 ||
      tool == 3 &&
          const {
            Issue.passive,
            Issue.loose,
            Issue.svo,
          }.contains(Issue.values[part]);
  UdDocument? syntax;
  if (useModel && text.isNotEmpty) {
    try {
      syntax = await parseWithUdpipe(
        text,
        pt,
        level: switch (tool) {
          4 => UdLevel.boundaries,
          1 || 2 => UdLevel.tags,
          _ => UdLevel.dependencies,
        },
        isCurrent: isCurrent,
      );
    } catch (_) {
      onParserError?.call();
    }
  }
  if (isCurrent?.call() == false) return [];
  // Only immutable request data goes to a worker. Never capture the library,
  // its platform backend, the editor state or the cancellation callback.
  final request = (
    text: text,
    original: original,
    tool: tool,
    part: part,
    pt: pt,
    classes: classes,
    syntax: syntax,
    hideCommon: db.prefs['hideCommon'] != 'no',
    openings: db.prefs['svoStartOnly'] == 'yes',
  );
  final matches = text.length >= longNoteThreshold
      ? await _inBackground(request)
      : _collectMatches(request);
  if (isCurrent?.call() == false) return [];
  if (tool != 0) return matches;
  final errors = await dictionaryCheck(pt ? 'pt' : 'en', [
    for (final f in matches)
      if (f.note == null) f.word,
  ]);
  if (isCurrent?.call() == false) return [];
  final corrections = <Finding>[];
  for (final match in matches) {
    if (match.note == null) {
      final suggestions = errors[match.word];
      if (suggestions == null) continue;
      match.suggestions = suggestions;
    }
    corrections.add(match);
  }
  return _byFrequency(corrections);
}

typedef _ReviewRequest = ({
  String text,
  String original,
  int tool,
  int part,
  bool pt,
  bool hideCommon,
  bool openings,
  Set<WordClass>? classes,
  UdDocument? syntax,
});

Future<List<Finding>> _inBackground(_ReviewRequest request) =>
    Isolate.run(() => _collectMatches(request));

List<Finding> _collectMatches(_ReviewRequest request) {
  final (
    :text,
    :original,
    :tool,
    :part,
    :pt,
    :hideCommon,
    :openings,
    :classes,
    :syntax,
  ) = request;
  switch (tool) {
    case 0:
      // Keep suggestions with different meanings or replacements separate.
      final corrections = <(String, String?, String), Finding>{};
      for (final f in grammar(text, pt, syntax: syntax)) {
        final key = (f.word, f.note, f.suggestions.single);
        final previous = corrections[key];
        if (previous == null) {
          corrections[key] = f;
        } else if (previous.ranges.last != f.ranges.single) {
          previous.ranges.add(f.ranges.single);
        }
      }
      final groups = <String, Finding>{};
      for (final m in words.allMatches(text)) {
        final w = m[0]!;
        groups
            .putIfAbsent(w, () => Finding(w))
            .ranges
            .add(TextRange(start: m.start, end: m.end));
      }
      return [...corrections.values, ...groups.values];
    case 1:
      final ignored = _common[pt ? 0 : 1];
      final groups = <String, Finding>{};
      final lemmas = syntax == null ? null : _lemmas(syntax, pt);
      for (final m in words.allMatches(text)) {
        final token = Token(m);
        final w = lemmas?[token.range] ?? token.key;
        if (hideCommon &&
            (token.key.length < 3 ||
                ignored.contains(token.key) ||
                ignored.contains(w)))
          continue;
        groups
            .putIfAbsent(w, () => Finding(w))
            .ranges
            .add(TextRange(start: m.start, end: m.end));
      }
      final repeats = _byFrequency(
        groups.values.where((g) => g.ranges.length > 1),
      );
      return [
        for (final (i, g) in repeats.indexed)
          Finding(g.word, tone: i)..ranges.addAll(g.ranges),
      ];
    case 2:
      final selected = classes ?? {WordClass.values[part]};
      if (syntax != null)
        return _byFrequency(_classified(text, syntax, pt, selected));
      final groups = <Object, Finding>{};
      for (final sentence in sentences(text)) {
        for (final (i, token) in sentence.tokens.indexed) {
          for (final pos in _classify(sentence.tokens, i, pt)) {
            if (selected.contains(pos))
              _collect(groups, token.key, token.range, tone: pos.index);
          }
        }
      }
      return _byFrequency(groups.values);
    case 3:
      final issue = Issue.values[part];
      // The openings preference applies to the SVO branch only.
      return _byFrequency(
        syntax == null
            ? _issues(text, pt, issue, openings: openings)
            : _syntaxIssues(original, syntax, pt, issue, openings: openings),
      );
    case 4:
      return _lengths(text, pt, LengthFilter.values[part], syntax, original);
    default:
      return [];
  }
}

List<Finding> _lengths(
  String text,
  bool pt,
  LengthFilter filter,
  UdDocument? syntax,
  String original,
) {
  final lines = syntax == null
      ? sentences(text).toList()
      : _modelSentences(text, syntax);
  if (lines.isEmpty) return [];
  var shortest = lines.first.count, longest = shortest;
  final rhythm = <int>{};
  for (final (i, s) in lines.indexed) {
    if (s.count < shortest) shortest = s.count;
    if (s.count > longest) longest = s.count;
    if (i >= 2 && filter == LengthFilter.rhythm) {
      final a = lines[i - 2].count, b = lines[i - 1].count;
      if ((a - b).abs() <= 2 &&
          (a - s.count).abs() <= 2 &&
          (b - s.count).abs() <= 2) {
        rhythm.addAll([i - 2, i - 1, i]);
      }
    }
  }
  final results = <Finding>[];
  for (final (i, line) in lines.indexed) {
    final n = line.count;
    final include = switch (filter) {
      LengthFilter.long => n >= 30,
      LengthFilter.short => n <= 5,
      LengthFilter.longest => n == longest,
      LengthFilter.shortest => n == shortest,
      LengthFilter.equal =>
        (i > 0 && lines[i - 1].count == n) ||
            (i + 1 < lines.length && lines[i + 1].count == n),
      LengthFilter.rhythm => rhythm.contains(i),
    };
    if (!include) continue;
    final unit = pt
        ? (n == 1 ? 'palavra' : 'palavras')
        : (n == 1 ? 'word' : 'words');
    final number = i + 1;
    results.add(
      Finding(
        line.range.textInside(original),
        tone: i % 2,
        label: '#$number · $n $unit',
      )..ranges.add(line.range),
    );
  }
  return results;
}

// Keep a single parsed vocabulary on a worker isolate while typing.
// Only a language change replaces it, so an edit does not rebuild 400k roots.
typedef _Errors = Map<String, List<String>>;
typedef _Checker = _Errors Function(List<String>);
typedef _Job = (SendPort, String, List<String>);

final _worker = _spawnWorker();
Future<SendPort> _spawnWorker() async {
  final ready = ReceivePort();
  try {
    await Isolate.spawn(_serve, ready.sendPort, debugName: 'Folio spelling');
    return await ready.first as SendPort;
  } finally {
    ready.close();
  }
}

void _serve(SendPort ready) async {
  final commands = ReceivePort();
  ready.send(commands.sendPort);
  String? loaded;
  _Checker? check;
  Timer? idle;
  await for (final message in commands) {
    final (reply, lang, keys) = message as _Job;
    idle?.cancel();
    try {
      if (loaded != lang || check == null) {
        final assets = ReceivePort();
        try {
          check = null;
          reply.send(assets.sendPort);
          final data = await assets.first.timeout(const Duration(seconds: 30));
          if (data is! (String, String))
            throw const FormatException('Dictionary assets');
          check = _dictionary(data.$1, data.$2, lang == 'pt');
          loaded = lang;
        } finally {
          assets.close();
        }
      }
      reply.send(check!(keys));
    } catch (error) {
      reply.send(error.toString());
    } finally {
      idle = Timer(const Duration(minutes: 3), () {
        check = null;
        loaded = null;
      });
    }
  }
}

Future<_Errors> dictionaryCheck(String lang, List<String> keys) async {
  if (keys.isEmpty) return {};
  final base = 'assets/dictionaries/$lang';
  final worker = await _worker;
  final reply = ReceivePort();
  try {
    worker.send((reply.sendPort, lang, keys));
    await for (final result in reply.timeout(const Duration(seconds: 30))) {
      if (result is SendPort) {
        try {
          final files = await Future.wait([
            rootBundle.loadString('$base.dic', cache: false),
            rootBundle.loadString('$base.aff', cache: false),
          ]);
          result.send((files.first, files.last));
        } catch (_) {
          result.send(null);
          rethrow;
        }
      } else if (result is _Errors) {
        return result;
      } else {
        throw const FormatException('Dictionary analysis');
      }
    }
    throw StateError('Dictionary worker');
  } finally {
    reply.close();
  }
}

_Checker _dictionary(String dic, String aff, bool pt) {
  final roots = <String, String>{};
  for (final line in dic.split('\n').skip(1)) {
    final s = line.trim().split('/');
    if (s.first.isNotEmpty) roots[s.first] = s.length > 1 ? s[1] : '';
  }
  final rules = <String, List<(String, String, RegExp)>>{};
  final space = RegExp(r'\s+');
  for (final line in aff.split('\n')) {
    final fields = line.trim().split(space);
    if (fields.length < 5 ||
        !['SFX', 'PFX'].contains(fields[0]) ||
        fields[4].startsWith('#'))
      continue;
    final prefix = fields[0] == 'PFX';
    final add = fields[3] == '0' ? '' : fields[3].split('/').first;
    final rule = RegExp(prefix ? '^' + fields[4] : fields[4] + r'$');
    (rules[(prefix ? 'p' : 's') + add] ??= []).add((
      fields[1],
      fields[2] == '0' ? '' : fields[2],
      rule,
    ));
  }
  bool known(String w) {
    if (roots.containsKey(w)) return true;
    for (int i = 0; i <= w.length; i++) {
      for (final prefix in [true, false]) {
        final list =
            rules[prefix ? 'p' + w.substring(0, i) : 's' + w.substring(i)];
        if (list == null) continue;
        for (final r in list) {
          final stem = prefix
              ? r.$2 + w.substring(i)
              : w.substring(0, i) + r.$2;
          if ((roots[stem]?.contains(r.$1) ?? false) && r.$3.hasMatch(stem))
            return true;
        }
      }
    }
    return false;
  }

  const marks = {
    'a': 'áãâà',
    'e': 'éê',
    'i': 'í',
    'o': 'óõô',
    'u': 'úü',
    'c': 'ç',
  };
  final alphabet = "abcdefghijklmnopqrstuvwxyz'áéíóúâêôãõçà".split('');
  List<String>? inspect(String original) {
    final w = wordKey(original);
    if (w.isEmpty ||
        w.length > 45 ||
        known(original.replaceAll('’', "'")) ||
        known(w))
      return null;
    final suggestions = <String>{};
    void check(String s) {
      if (s == w || !roots.containsKey(s)) return;
      final styled = _caseLike(original, s);
      suggestions.add(
        original.contains('’') ? styled.replaceAll("'", '’') : styled,
      );
    }

    // Accents and neighbouring key swaps often recover the intended word
    // before more distant single-letter substitutions fill the suggestion list.
    for (var i = 0; i < w.length && suggestions.length < 5; i++) {
      if (i + 1 < w.length && w[i] != w[i + 1]) {
        check(w.replaceRange(i, i + 2, w[i + 1] + w[i]));
      }
      if (!pt) continue;
      for (final accent in (marks[w[i]] ?? '').split('')) {
        final candidate = w.replaceRange(i, i + 1, accent);
        check(candidate);
        // Words such as "coração" and "açúcar" need two diacritics.
        if (w.length > 24) continue;
        for (int j = i + 1; j < w.length; j++) {
          final choices = marks[w[j]];
          if (choices == null) continue;
          for (final other in choices.split('')) {
            check(candidate.replaceRange(j, j + 1, other));
          }
        }
      }
    }
    for (var i = 0; i <= w.length && suggestions.length < 5; i++) {
      final left = w.substring(0, i),
          right = i < w.length ? w.substring(i + 1) : '';
      check(left + right);
      for (final c in alphabet) {
        check(left + c + right);
        check(left + c + w.substring(i));
      }
    }
    return suggestions.take(5).toList();
  }

  // Reuse checks for unchanged words while the author types. Bound the
  // cache and discard it with the dictionary on a language change.
  final cache = <String, List<String>?>{};
  return (List<String> keys) {
    final result = <String, List<String>>{};
    for (final original in keys) {
      if (original.length > 90) continue;
      if (cache.length >= 8192 && !cache.containsKey(original)) {
        cache.remove(cache.keys.first);
      }
      final choices = cache.putIfAbsent(original, () => inspect(original));
      if (choices != null) result[original] = choices;
    }
    return result;
  };
}
