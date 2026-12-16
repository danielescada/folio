import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../review/review.dart';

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

// All offsets stay in the original Markdown, including during IME composition.
class Manuscript extends TextEditingController {
  Manuscript(String value) : super(text: value);
  List<_Mark> _marks = [];
  bool _spelling = false;
  void highlight(List<Finding> found, bool spelling) {
    final marks = <TextRange, _Mark>{};
    for (final item in found) {
      for (final range in item.ranges) {
        final mark = marks.putIfAbsent(range, () => _Mark(range, item.tone));
        if (mark.tone != item.tone) mark.second = item.tone;
      }
    }
    _marks = marks.values.toList()
      ..sort((a, b) => a.range.start.compareTo(b.range.start));
    _spelling = spelling;
    notifyListeners();
  }

  void surround(String left, [String? right]) {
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

  void prefix(String marker) {
    final range = selection.isValid
        ? selection
        : TextSelection.collapsed(offset: text.length);
    final start = range.start == 0
        ? 0
        : text.lastIndexOf('\n', range.start - 1) + 1;
    final lines = text.substring(start, range.end).split('\n');
    final remove = lines.every((line) => line.startsWith(marker));
    final adjusted = lines.indexed
        .map((entry) {
          final (i, line) = entry;
          final symbol = marker == '1. ' ? (i + 1).toString() + '. ' : marker;
          return remove ? line.substring(marker.length) : symbol + line;
        })
        .join('\n');
    value = TextEditingValue(
      text: text.replaceRange(start, range.end, adjusted),
      selection: TextSelection.collapsed(offset: start + adjusted.length),
    );
  }

  static final _prefix = RegExp(r'^(#{1,6}|>|[-+*])([ \t]+)');
  static final _inline = RegExp(
    r'(?<!\\)(?:\*\*\*[^*\n]+?\*\*\*|\*\*[^*\n]+?\*\*|(?<!\*)\*(?![\s*])[^*\n]+?(?<!\s)\*(?!\*)|'
    r'(?<!\w)___[^_\n]+___(?!\w)|(?<!\w)__[^_\n]+__(?!\w)|(?<!\w)_[^_\n]+_(?!\w)|'
    r'~~[^~\n]+~~|\x60[^\x60\n]+\x60|\[[^\]\n]+\]\((?:[^()\n]|\([^()\n]*\))*\))',
  );
  bool _showMarkdown = true;
  bool get showMarkdown => _showMarkdown;
  set showMarkdown(bool value) {
    if (value == _showMarkdown) return;
    _showMarkdown = value;
    notifyListeners();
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
        spans.add(TextSpan(text: text.substring(a, next), style: extra));
        a = next;
      }
    }

    final muted = TextStyle(
      color: dark ? const Color(0xff8ca499) : const Color(0xff829389),
    );
    void marker(int start, int end, {bool bullet = false}) {
      if (end <= start) return;
      if (showMarkdown) {
        emit(start, end, muted);
      } else {
        spans.add(_RenderedMarker(text.substring(start, end), bullet));
      }
    }

    void inline(int from, int to, TextStyle? base, int depth) {
      if (from >= to) return;
      if (depth > 4) {
        emit(from, to, base);
        return;
      }
      final source = text.substring(from, to);
      int cursor = from;
      for (final m in _inline.allMatches(source)) {
        final a = from + m.start, b = from + m.end, s = m[0]!;
        emit(cursor, a, base);
        int left = 1, right = 1;
        TextStyle emphasis;
        if (s.startsWith('[')) {
          right = s.length - s.indexOf('](');
          emphasis = TextStyle(
            color: Theme.of(context).colorScheme.primary,
            decoration: TextDecoration.underline,
          );
        } else if (s.startsWith('~~')) {
          left = right = 2;
          emphasis = const TextStyle(decoration: TextDecoration.lineThrough);
        } else if (s.startsWith('\x60')) {
          emphasis = const TextStyle(fontFamily: 'monospace');
        } else {
          left = right = s.startsWith(s[0] * 3)
              ? 3
              : s.startsWith(s[0] * 2)
              ? 2
              : 1;
          emphasis = TextStyle(
            fontWeight: left >= 2 ? FontWeight.bold : null,
            fontStyle: left != 2 ? FontStyle.italic : null,
          );
        }
        marker(a, a + left);
        final style = base?.merge(emphasis) ?? emphasis;
        if (s.startsWith('\x60')) {
          emit(a + left, b - right, style);
        } else {
          inline(a + left, b - right, style, depth + 1);
        }
        marker(b - right, b);
        cursor = b;
      }
      emit(cursor, to, base);
    }

    var offset = 0;
    String? fence;
    while (offset < text.length) {
      final newline = text.indexOf('\n', offset);
      final end = newline < 0 ? text.length : newline;
      final line = text.substring(offset, end);
      final code = _fenced.firstMatch(line);
      if (fence != null || code != null) {
        if (fence == null) {
          fence = code![1]!;
          marker(offset, end);
        } else if (code != null &&
            code[1]!.startsWith(fence) &&
            code[2]!.trim().isEmpty) {
          fence = null;
          marker(offset, end);
        } else {
          emit(offset, end, const TextStyle(fontFamily: 'monospace'));
        }
      } else {
        final prefix = _prefix.firstMatch(line);
        TextStyle? base;
        if (prefix != null) {
          final symbol = prefix[1]!;
          if (symbol.startsWith('#')) {
            base = TextStyle(
              fontSize:
                  (style?.fontSize ?? 19) * (symbol.length == 1 ? 1.45 : 1.2),
              fontWeight: FontWeight.bold,
            );
          } else if (symbol == '>') {
            base = const TextStyle(fontStyle: FontStyle.italic);
          }
          marker(offset, offset + prefix.end, bullet: base == null);
          offset += prefix.end;
        }
        inline(offset, end, base, 0);
      }
      if (newline < 0) break;
      emit(end, end + 1, null);
      offset = end + 1;
    }
    return TextSpan(style: style, children: spans);
  }

  static final _fenced = RegExp(r'^ {0,3}(\x60{3,}|~{3,})(.*)$');
}

// The paragraph sees one zero-width joiner per UTF-16 code unit. EditableText,
// clipboard, undo and selection still see the original Markdown via TextSpan.
class _RenderedMarker extends TextSpan {
  _RenderedMarker(String source, bool bullet)
    : rendered = bullet ? '•' + source.substring(1) : '\u2060' * source.length,
      super(text: source, semanticsLabel: bullet ? '• ' : '');
  final String rendered;
  @override
  void build(
    ui.ParagraphBuilder builder, {
    TextScaler textScaler = TextScaler.noScaling,
    List<PlaceholderDimensions>? dimensions,
  }) {
    builder.addText(rendered);
  }
}
