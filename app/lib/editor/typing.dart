part of 'manuscript.dart';

enum FocusScopeMode { full, paragraph, sentence }

extension WritingAids on Manuscript {
  TextRange get focusRange {
    final s = selection;
    if (focusMode == FocusScopeMode.full || !s.isValid || !s.isCollapsed)
      return TextRange.empty;
    final pos = s.extentOffset;
    var start = pos == 0 ? 0 : text.lastIndexOf('\n', pos - 1) + 1;
    var end = text.indexOf('\n', pos);
    if (end < 0) end = text.length;
    if (focusMode == FocusScopeMode.sentence) {
      final base = start;
      final sentence = RegExp(r'''[.!?…]+["'”’)]*(?:[ \t]+|$)''');
      for (final boundary in sentence.allMatches(text.substring(start, end))) {
        final split = base + boundary.end;
        if (split > pos || split == end)
          return TextRange(start: start, end: split);
        start = split;
      }
    }
    return TextRange(start: start, end: end);
  }

  // Limit substitutions to a single inserted keystroke. Keep composition,
  // replaced selections, multi-character paste and code completely literal.
  TextEditingValue? _smart(TextEditingValue next) {
    if (!smartPunctuation ||
        !selection.isValid ||
        !selection.isCollapsed ||
        value.isComposingRangeValid ||
        next.isComposingRangeValid ||
        !next.selection.isCollapsed ||
        next.text.length != text.length + 1)
      return null;
    final pos = selection.start;
    if (next.selection.start != pos + 1) return null;
    final c = next.text[pos];
    if (!['"', "'", "-", " "].contains(c)) return null;
    final before = text.substring(0, pos);
    final dash =
        c == '-' &&
        before.endsWith('-') &&
        !before.endsWith('--') &&
        before != '-' &&
        !before.endsWith('\n-');
    final dialogue =
        portuguese && c == ' ' && (before == '--' || before.endsWith('\n--'));
    if (!dash && !dialogue && c != '"' && c != "'") return null;
    if (next.text.replaceRange(pos, pos + 1, '') != text) return null;
    final doc = _view ?? _parse(text);
    final line = doc.lines[doc.index(pos, raw: showMarkdown)];
    if (line.literal || line.delimiter) return null;
    final start = showMarkdown ? line.sourceStart : line.start;
    final prefix = before.substring(start);
    if (prefix.endsWith('\\') ||
        prefix.contains(RegExp(r'\]\([^)]*$')) ||
        RegExp(r'(?<!\\)\x60').allMatches(prefix).length.isOdd ||
        doc
            .styles(
              showMarkdown ? doc.project(pos) : pos,
              showMarkdown ? doc.project(pos) : pos,
            )
            .any((tag) => tag.$1 == '\x60'))
      return null;
    if (dash || dialogue) {
      final output = dialogue ? '— ' : '—';
      final from = pos - (dialogue ? 2 : 1);
      return next.copyWith(
        text: next.text.replaceRange(from, pos + 1, output),
        selection: TextSelection.collapsed(offset: from + output.length),
      );
    }
    final opening = prefix.isEmpty || RegExp(r'[\s(\[“‘—]$').hasMatch(prefix);
    final quote = c == '"' ? (opening ? '“' : '”') : (opening ? '‘' : '’');
    return next.copyWith(text: next.text.replaceRange(pos, pos + 1, quote));
  }
}
