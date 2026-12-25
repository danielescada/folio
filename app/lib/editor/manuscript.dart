import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../review/review.dart';

part 'markdown_document.dart';
part 'search.dart';
part 'typing.dart';
part 'blocks.dart';

// Space consecutive colors around the hue circle, including beyond the
// first seven groups in a long list of repeated words.
Color reviewColor(int tone, bool dark, {bool strong = false}) {
  final hue = (209 + tone * 137.508) % 360;
  return HSLColor.fromAHSL(
    1,
    hue,
    dark ? .57 : .73,
    strong ? (dark ? .74 : .37) : (dark ? .225 : .865),
  ).toColor();
}

class _Mark {
  _Mark(this.range, this.tone);
  final TextRange range;
  final int tone;
  int? second;
}

// History stores source text even when a formatting command does not change
// the displayed string. A plain TextEditingValue cannot undo that change.
typedef _Snapshot = (String, TextSelection);

class Manuscript extends TextEditingController {
  Manuscript(String value) : super(text: value);

  bool smartPunctuation = false, portuguese = false;
  FocusScopeMode focusMode = FocusScopeMode.full;
  double paragraphSpacing = 0;
  void refreshStyles() => notifyListeners();
  _Markdown? _view;
  _Markdown? _lastDocument;

  _Markdown _parse(String source) {
    final last = _lastDocument;
    if (last != null && last.source == source) return last;
    return _lastDocument = _Markdown(source, last);
  }

  List<_Tag>? _typing;
  final _past = <_Snapshot>[], _future = <_Snapshot>[];
  DateTime? _groupStart;
  final List<_Mark> _sourceMarks = [];

  String get markdown => _view?.source ?? text;
  @override
  set text(String source) {
    _remember();
    _typing = null;
    _setSource(source, const TextSelection.collapsed(offset: -1));
  }

  bool get showMarkdown => _view == null;
  TextSelection get _range => selection.isValid
      ? selection
      : TextSelection.collapsed(offset: text.length);
  TextSelection get sourceSelection =>
      _view?.mapSelection(_range, toSource: true) ?? _range;

  set showMarkdown(bool show) {
    if (show == showMarkdown) return;
    final doc = _view ?? _parse(text);
    final mapped = doc.mapSelection(selection, toSource: show);
    _view = show ? null : doc;
    _typing = null;
    _groupStart = null;
    _mapMarks();
    _publish(
      TextEditingValue(
        text: show ? doc.source : doc.visible,
        selection: mapped,
      ),
    );
  }

  void _publish(TextEditingValue next) {
    if (value == next) {
      notifyListeners();
    } else {
      super.value = next;
    }
  }

  void _remember({bool typing = false}) {
    final now = DateTime.now();
    final last = _groupStart;
    if (last == null || !typing || now.difference(last).inMilliseconds > 500) {
      _groupStart = typing ? now : null;
      _past.add((markdown, sourceSelection));
      var size = 0;
      for (int i = _past.length - 1; i > 0; i--) {
        size += _past[i].$1.length;
        if (size > 4000000 || _past.length - i >= 80) {
          _past.removeRange(0, i);
          break;
        }
      }
    }
    _future.clear();
  }

  void undo() => _restore(_past, _future);
  void redo() => _restore(_future, _past);

  void _restore(List<_Snapshot> from, List<_Snapshot> to) {
    if (from.isEmpty) return;
    to.add((markdown, sourceSelection));
    final (source, caret) = from.removeLast();
    _groupStart = null;
    _typing = null;
    _setSource(source, caret);
  }

  void _setSource(String source, TextSelection rawSelection) {
    if (!showMarkdown) _view = _parse(source);
    final visible =
        _view?.mapSelection(rawSelection, toSource: false) ?? rawSelection;
    _publish(
      TextEditingValue(text: _view?.visible ?? source, selection: visible),
    );
  }

  TextRange visibleRange(TextRange source) {
    final doc = _view;
    return doc == null
        ? source
        : TextRange(
            start: doc.project(source.start),
            end: doc.project(source.end),
          );
  }

  void correct(TextRange range, String replacement) {
    final end = range.start + replacement.length;
    _remember();
    _typing = null;
    _setSource(
      markdown.replaceRange(range.start, range.end, replacement),
      TextSelection.collapsed(offset: end),
    );
  }

  List<_Tag> get _styles =>
      _typing ?? _view?.styles(_range.start, _range.end) ?? const [];
  bool active(String marker) =>
      !showMarkdown && _styles.any((t) => _kind(t) == marker);

  // Prefer the actual caret/selection to an unconstrained text diff: in
  // "aaa", inserting or deleting 'a' can otherwise change the wrong style.
  (int, int, String) _change(TextEditingValue next) {
    final old = text, input = next.text;
    final s = _range;
    final delta = input.length - old.length;
    if (!s.isCollapsed &&
        s.end + delta >= s.start &&
        input.startsWith(old.substring(0, s.start)) &&
        input.endsWith(old.substring(s.end))) {
      return (s.start, s.end, input.substring(s.start, s.end + delta));
    }
    var a = 0, b = old.length, c = input.length;
    final caret = next.selection.isValid ? next.selection.end : c;
    while (c > caret &&
        b > 0 &&
        old.codeUnitAt(b - 1) == input.codeUnitAt(c - 1)) {
      b--;
      c--;
    }
    while (a < b && a < c && old.codeUnitAt(a) == input.codeUnitAt(a)) {
      a++;
    }
    while (b > a && c > a && old.codeUnitAt(b - 1) == input.codeUnitAt(c - 1)) {
      b--;
      c--;
    }
    return (a, b, input.substring(a, c));
  }

  @override
  set value(TextEditingValue next) {
    if (next.text == text) {
      if (next.selection != selection && selection.isValid) {
        _typing = null;
        _groupStart = null;
      }
      super.value = next;
      return;
    }
    final smart = _smart(next);
    if (smart != null) {
      // Keep exactly what was typed one undo away, including in rich text.
      _accept(next);
      _remember();
      final (a, b, insert) = _change(smart);
      final source =
          _view?.replace(a, b, insert, _typing ?? _view!.styles(a, b)) ??
          smart.text;
      if (_view != null) _view = _parse(source);
      _publish(smart.copyWith(text: _view?.visible ?? source));
      return;
    }
    _accept(next);
  }

  void _accept(TextEditingValue next) {
    if (_continueList(next)) return;
    final doc = _view;
    if (doc == null) {
      _remember(typing: true);
      super.value = next;
      return;
    }
    final (a, b, insert) = _change(next);
    final tags = _typing ?? doc.styles(a, b);
    final raw = doc.replace(a, b, insert, tags);
    _remember(typing: selection.isCollapsed && !insert.contains('\n'));
    final parsed = _parse(raw);
    _view = parsed;
    if (insert.contains('\n')) _typing = null;
    if (parsed.visible == next.text) {
      super.value = next;
      return;
    }

    // Pasting Markdown or completing a typed delimiter can hide characters
    // on both sides of the insertion. The platform only gets visible offsets.
    final delta = parsed.visible.length - next.text.length;
    int shift(int pos) =>
        pos < 0 ? pos : (pos + delta).clamp(0, parsed.visible.length);
    _publish(
      TextEditingValue(
        text: parsed.visible,
        selection: next.selection.copyWith(
          baseOffset: shift(next.selection.baseOffset),
          extentOffset: shift(next.selection.extentOffset),
        ),
      ),
    );
  }

  void _toggle(String marker, {String? url}) {
    final r = _range;
    if (r.isCollapsed) {
      _typing = _withStyle(_styles, marker, !active(marker), url: url);
      _groupStart = null;
      notifyListeners();
      return;
    }
    final raw = _view!.format(r.start, r.end, marker, url: url);
    if (raw == markdown) return;
    _remember();
    _typing = null;
    _view = _parse(raw);
    _publish(
      TextEditingValue(
        text: _view!.visible,
        selection: r.copyWith(
          baseOffset: math.min(r.baseOffset, _view!.visible.length),
          extentOffset: math.min(r.extentOffset, _view!.visible.length),
        ),
      ),
    );
  }

  List<_Mark> _marks = [];
  bool _spelling = false;
  void highlight(List<Finding> found, bool spelling) {
    if (found.isEmpty && _sourceMarks.isEmpty) return;
    final marks = <TextRange, _Mark>{};
    for (final item in found) {
      for (final range in item.ranges) {
        final mark = marks.putIfAbsent(range, () => _Mark(range, item.tone));
        if (mark.tone != item.tone) mark.second = item.tone;
      }
    }
    _sourceMarks
      ..clear()
      ..addAll(marks.values)
      ..sort((a, b) => a.range.start.compareTo(b.range.start));
    _spelling = spelling;
    _mapMarks();
    notifyListeners();
  }

  void surround(String left, [String? right]) {
    if (!showMarkdown) {
      _toggle(left);
      return;
    }
    final end = right ?? left;
    final range = selection.isValid
        ? selection
        : TextSelection.collapsed(offset: text.length);
    final a = range.start, b = range.end;
    final remove =
        text.substring(0, a).endsWith(left) &&
        text.substring(b).startsWith(end);
    final content = range.textInside(text);
    final start = remove ? a - left.length : a + left.length;
    value = TextEditingValue(
      text: remove
          ? text.replaceRange(a - left.length, b + end.length, content)
          : text.replaceRange(a, b, left + content + end),
      selection: TextSelection(
        baseOffset: start,
        extentOffset: start + content.length,
      ),
    );
  }

  void addLink(String? label, String address) {
    final url = address
        .replaceAll(' ', '%20')
        .replaceAll('(', '%28')
        .replaceAll(')', '%29');
    if (label == null) {
      _toggle('[', url: url);
      return;
    }
    final r = _range;
    final tags = _withStyle(_styles, '[', true, url: url);
    final raw = _view!.replace(r.start, r.end, label, tags);
    _remember();
    _typing = null;
    _view = _parse(raw);
    _publish(
      TextEditingValue(
        text: _view!.visible,
        selection: TextSelection.collapsed(
          offset: math.min(r.start + label.length, _view!.visible.length),
        ),
      ),
    );
  }

  void _mapMarks() {
    _marks = showMarkdown
        ? _sourceMarks
        : [
            for (final mark in _sourceMarks)
              _Mark(visibleRange(mark.range), mark.tone)..second = mark.second,
          ];
  }

  static final _linePrefix = RegExp(r'^(#{1,6}|>|[-+*]|\d{1,9}\.)[ \t]');

  // Enter at the end of an item continues a list. Enter on an empty item
  // finishes it. Leave pasted blocks, composition and code to the normal path.
  bool _continueList(TextEditingValue next) {
    if (next.text.length != text.length + 1 ||
        !selection.isValid ||
        !selection.isCollapsed ||
        next.isComposingRangeValid ||
        !next.selection.isCollapsed)
      return false;
    final pos = selection.start;
    if (next.selection.start != pos + 1 ||
        next.text[pos] != '\n' ||
        (pos < text.length && text[pos] != '\n'))
      return false;
    final doc = _view ?? _parse(text);
    final line = doc.lines[doc.index(pos, raw: showMarkdown)];
    if (line.literal || line.delimiter) return false;
    final token = _linePrefix.firstMatch(line.raw)?[1];
    if (token == null ||
        token.startsWith('#') ||
        token == '>' ||
        next.text.replaceRange(pos, pos + 1, '') != text)
      return false;
    final empty = line.raw.substring(token.length).trim().isEmpty;
    final number = token.endsWith('.')
        ? int.parse(token.substring(0, token.length - 1))
        : null;
    if (number == 999999999) return false;
    final symbol = number == null ? token : '${number + 1}.';
    final insert = empty ? '' : '\n$symbol ';
    final start = empty ? line.sourceStart : line.sourceEnd;
    _remember();
    _typing = null;
    _setSource(
      doc.source.replaceRange(start, line.sourceEnd, insert),
      TextSelection.collapsed(offset: start + insert.length),
    );
    return true;
  }

  void prefix(String marker) {
    final doc = _view ?? _parse(text);
    final range = sourceSelection;
    final first = doc.index(range.start, raw: true);
    var last = doc.index(range.end, raw: true);
    // A selection ending at column zero excludes the following paragraph.
    if (last > first &&
        (showMarkdown
            ? range.end == doc.lines[last].sourceStart
            : _range.end == doc.lines[last].start))
      last--;
    final edits = <(_Line, String)>[];
    bool matches(String old) => switch (marker) {
      '1. ' => old.endsWith('. '),
      '- ' => const {'- ', '* ', '+ '}.contains(old),
      _ => old == marker,
    };
    for (var i = first; i <= last; i++) {
      final line = doc.lines[i];
      if (line.delimiter ||
          line.literal ||
          (first != last && line.raw.trim().isEmpty))
        continue;
      final prefix = _linePrefix.firstMatch(line.raw)?[0] ?? '';
      edits.add((line, prefix));
    }
    if (edits.isEmpty) return;
    final remove = edits.every((e) => matches(e.$2.replaceAll('\t', ' ')));
    final out = StringBuffer();
    var cursor = 0;
    var base = range.baseOffset, extent = range.extentOffset;
    for (final (i, edit) in edits.indexed) {
      final (line, old) = edit;
      final at = line.sourceStart;
      final replacement = remove
          ? ''
          : marker == '1. '
          ? '${i + 1}. '
          : marker;
      out.write(doc.source.substring(cursor, at));
      out.write(replacement);
      cursor = at + old.length;
      int delta(int offset) => offset < at
          ? 0
          : replacement.length - math.min(offset - at, old.length);
      base += delta(range.baseOffset);
      extent += delta(range.extentOffset);
    }
    out.write(doc.source.substring(cursor));
    _remember();
    _typing = null;
    _setSource(
      out.toString(),
      range.copyWith(baseOffset: base, extentOffset: extent),
    );
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final spans = <InlineSpan>[];
    final colors = <(int, int?), TextStyle>{};
    final composing = withComposing && value.isComposingRangeValid
        ? value.composing
        : TextRange.empty;
    final focus = focusRange;
    int mark = 0;
    void emit(int a, int b, TextStyle? base) {
      while (a < b) {
        while (mark < _marks.length && _marks[mark].range.end <= a) {
          mark++;
        }
        var next = b;
        TextStyle? extra = base;
        if (mark < _marks.length) {
          final m = _marks[mark];
          final r = m.range;
          if (r.start <= a) {
            if (r.end < next) next = r.end;
            final paint = colors.putIfAbsent(
              (m.tone, m.second),
              () => _spelling
                  ? TextStyle(
                      decoration: TextDecoration.underline,
                      decorationStyle: TextDecorationStyle.wavy,
                      decorationColor: m.tone == 0
                          ? const Color(0xffe26257)
                          : const Color(0xff448ecc),
                    )
                  : TextStyle(
                      backgroundColor: reviewColor(m.tone, dark),
                      decoration: m.second == null
                          ? null
                          : TextDecoration.underline,
                      decorationColor: m.second == null
                          ? null
                          : reviewColor(m.second!, dark, strong: true),
                    ),
            );
            extra = extra?.merge(paint) ?? paint;
          } else if (r.start < next) {
            next = r.start;
          }
        }
        if (a >= composing.start && a < composing.end) {
          extra = (extra ?? const TextStyle()).copyWith(
            decoration: TextDecoration.underline,
          );
          if (composing.end < next) next = composing.end;
        } else if (a < composing.start && composing.start < next) {
          next = composing.start;
        }
        if (focus.isValid) {
          if (a < focus.start) next = math.min(next, focus.start);
          if (a < focus.end) next = math.min(next, focus.end);
          if (a < focus.start || a >= focus.end) {
            final ink =
                extra?.color ??
                style?.color ??
                Theme.of(context).colorScheme.onSurface;
            extra = (extra ?? const TextStyle()).copyWith(
              color: ink.withValues(alpha: .42),
            );
          }
        }
        spans.add(TextSpan(text: text.substring(a, next), style: extra));
        a = next;
      }
    }

    final muted = TextStyle(
      color: dark ? const Color(0xff8ca499) : const Color(0xff829389),
    );
    final doc = _view ?? _parse(text);
    for (final line in doc.lines) {
      final start = showMarkdown ? line.sourceStart : line.start;
      final end = showMarkdown ? line.sourceEnd : line.end;
      TextStyle? base;
      if (line.literal) {
        base = const TextStyle(fontFamily: 'monospace');
      } else if (line.prefix.startsWith('#')) {
        base = TextStyle(
          fontSize:
              (style?.fontSize ?? 19) *
              (line.prefix.startsWith('##') ? 1.2 : 1.45),
          fontWeight: FontWeight.bold,
        );
      } else if (line.prefix.startsWith('>')) {
        base = const TextStyle(fontStyle: FontStyle.italic);
      }
      var cursor = start;
      for (final run in line.runs) {
        final offset = start + (showMarkdown ? run.raw : run.start);
        emit(cursor, offset, muted);
        var face = line.bullet != null && run.start == 0 && showMarkdown
            ? muted
            : base;
        for (final tag in run.tags) {
          final emphasis = switch (_kind(tag)) {
            '**' => const TextStyle(fontWeight: FontWeight.bold),
            '*' => const TextStyle(fontStyle: FontStyle.italic),
            '[' => TextStyle(
              color: Theme.of(context).colorScheme.primary,
              decoration: TextDecoration.underline,
            ),
            '~~' => const TextStyle(decoration: TextDecoration.lineThrough),
            _ => const TextStyle(fontFamily: 'monospace'),
          };
          face = face?.merge(emphasis) ?? emphasis;
        }
        cursor = offset + run.text.length;
        emit(offset, cursor, face);
      }
      emit(cursor, end, muted);
      if (end < text.length)
        emit(
          end,
          end + 1,
          paragraphSpacing > 0
              ? TextStyle(
                  height: (style?.height ?? 1.72) + paragraphSpacing,
                  leadingDistribution: TextLeadingDistribution.even,
                )
              : null,
        );
    }
    return TextSpan(style: style, children: spans);
  }
}
