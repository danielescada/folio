import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:writer/editor/manuscript.dart';
import 'package:writer/main.dart';

import 'widget_test.dart' show example;

void main() {
  Manuscript note(String source) {
    final c = Manuscript(source)..showMarkdown = false;
    addTearDown(c.dispose);
    c.selection = TextSelection.collapsed(offset: c.text.length);
    return c;
  }

  void put(Manuscript c, String insert) {
    final s = c.selection;
    c.value = TextEditingValue(
      text: c.text.replaceRange(s.start, s.end, insert),
      selection: TextSelection.collapsed(offset: s.start + insert.length),
    );
  }

  void type(Manuscript c, String input) {
    for (final letter in input.characters) {
      put(c, letter);
    }
  }

  test('Literal punctuation never turns a format command into a fence', () {
    final c = note('~Olá~\n**Outro parágrafo**');
    c.selection = const TextSelection(baseOffset: 1, extentOffset: 4);
    c.surround('~~');
    expect(c.text, '~Olá~\nOutro parágrafo');
    expect(c.markdown, r'\~~~Olá~~\~' + '\n**Outro parágrafo**');
    c.undo();
    expect(c.markdown, '~Olá~\n**Outro parágrafo**');
    c.redo();
    expect(c.text, '~Olá~\nOutro parágrafo');
    final formula = note('9 * 3 = 27.');
    formula.selection = const TextSelection(baseOffset: 0, extentOffset: 5);
    formula.surround('**');
    expect(formula.text, '9 * 3 = 27.');
    expect(formula.markdown, r'**9 \* 3** = 27.');
    formula.selection = const TextSelection(baseOffset: 2, extentOffset: 3);
    put(formula, '');
    expect(formula.text, '9  3 = 27.');
    expect(formula.markdown, isNot(contains('\\')));
  });

  for (final raw in [true, false]) {
    test(
      'Number and unnumber complete lines, keep reversed selection (raw $raw)',
      () {
        const source = 'Um\nDois\n\nTrês\n# Fora';
        final c = note(source)..showMarkdown = raw;
        final end = c.text.indexOf('Três') + 5;
        c.selection = TextSelection(baseOffset: end, extentOffset: 0);
        c.prefix('1. ');
        expect(c.markdown, '1. Um\n2. Dois\n\n3. Três\n# Fora');
        expect(c.selection.baseOffset, greaterThan(c.selection.extentOffset));
        c.prefix('1. ');
        expect(c.markdown, source);
        c.undo();
        expect(c.markdown, startsWith('1. Um\n2. Dois'));
        c.redo();
        expect(c.markdown, source);
        c.selection = const TextSelection.collapsed(offset: 0);
        c.prefix('# ');
        c.prefix('## ');
        expect(c.markdown, startsWith('## Um\n'));
        c.prefix('## ');
        expect(c.markdown, source);
      },
    );

    test('Enter continues lists and ends empty items (raw $raw)', () {
      for (final (first, second) in [
        ('9. ', '10. '),
        ('- ', '- '),
        ('+ ', '+ '),
      ]) {
        final c = note(first + '**Café**')..showMarkdown = raw;
        put(c, '\n');
        expect(c.markdown, first + '**Café**\n' + second);
        expect(c.selection.extentOffset, c.text.length);
        put(c, '\n');
        expect(c.markdown, first + '**Café**\n');
        c.undo();
        expect(c.markdown, endsWith(second));
        put(c, 'Pão\nFim');
        expect(c.markdown, endsWith(second + 'Pão\nFim'));
      }
    });
  }

  test('Line reuse follows fence changes and maps subsequent offsets', () {
    final c = note('top\n**bold**\n*next*\nend');
    c.selection = const TextSelection.collapsed(offset: 0);
    put(c, '```\n');
    expect(c.text, '\ntop\n**bold**\n*next*\nend');
    c.selection = TextSelection.collapsed(offset: c.text.indexOf('*next'));
    put(c, '```\n');
    expect(c.text, '\ntop\n**bold**\n\nnext\nend');
    final pos = c.text.indexOf('next');
    c.selection = TextSelection(baseOffset: pos, extentOffset: pos + 4);
    c.showMarkdown = true;
    expect(c.selection.textInside(c.text), 'next');
    c.showMarkdown = false;
    c.undo();
    expect(c.text, '\ntop\n**bold**\n*next*\nend');
    c.undo();
    expect(c.text, 'top\nbold\nnext\nend');
  });

  test(
    'Block styles preserve code and replace the full prefix at the caret',
    () {
      final c = note('```\n- test\n```\n# Título\nParágrafo');
      c.selection = TextSelection.collapsed(offset: c.text.indexOf('test') + 4);
      put(c, '\n');
      expect(c.markdown, contains('- test\n\n```'));
      c.selection = TextSelection(baseOffset: 0, extentOffset: c.text.length);
      c.prefix('> ');
      expect(c.markdown, '```\n- test\n\n```\n> Título\n> Parágrafo');
    },
  );

  test(
    'Typing Markdown by hand closes a span and the next space is outside',
    () {
      final c = note('');
      type(c, '**Bold**');
      expect(c.text, 'Bold');
      expect(c.selection.extentOffset, 4);
      expect(c.active('**'), isFalse);
      type(c, ' café.');
      expect(c.markdown, '**Bold** café.');
      expect(c.text, 'Bold café.');
      expect(c.selection.extentOffset, c.text.length);
    },
  );

  test(
    'Typing attributes do not write empty markers and survive word boundaries',
    () {
      final c = note('');
      c.surround('**');
      expect(c.markdown, '');
      expect(c.active('**'), isTrue);
      c.surround('**');
      expect(c.markdown, '');
      expect(c.active('**'), isFalse);
      c.surround('**');
      type(c, 'Pão de açúcar');
      expect(c.markdown, '**Pão de açúcar**');
      c.surround('**');
      type(c, ' e sal');
      expect(c.markdown, '**Pão de açúcar** e sal');
      expect(c.text, 'Pão de açúcar e sal');
    },
  );

  test('Switch emphasis while typing, then continue without either style', () {
    final c = note('');
    c.surround('**');
    type(c, 'Bold');
    c.surround('*');
    type(c, ' both');
    c.surround('*');
    type(c, ' bold');
    c.surround('**');
    type(c, ' plain');
    expect(c.text, 'Bold both bold plain');
    expect(c.markdown, '**Bold *both* bold** plain');
    final reloaded = note(c.markdown);
    expect(reloaded.text, c.text);
    reloaded.selection = const TextSelection.collapsed(offset: 7);
    expect(reloaded.active('*'), true);
    expect(reloaded.active('**'), true);
  });

  test('Combined emphasis stays combined over multiple letters', () {
    final c = note('');
    c.surround('**');
    c.surround('*');
    type(c, 'teste');
    expect(c.text, 'teste');
    expect(c.markdown, '***teste***');
  });

  test('Select, remove, reapply and undo a style independently of text', () {
    final c = note('🌳 **Clara** e *Ana*');
    c.selection = const TextSelection(baseOffset: 8, extentOffset: 3);
    c.surround('**');
    expect(c.markdown, '🌳 Clara e *Ana*');
    expect(c.selection.baseOffset, 8);
    c.surround('**');
    expect(c.markdown, '🌳 **Clara** e *Ana*');
    c.undo();
    expect(c.markdown, '🌳 Clara e *Ana*');
    c.redo();
    c.showMarkdown = true;
    expect(c.selection.textInside(c.text), 'Clara');
    c.undo();
    expect(c.text, '🌳 Clara e *Ana*');
    c.showMarkdown = false;
    c.redo();
    expect(c.markdown, '🌳 **Clara** e *Ana*');
  });

  test('Remove bold from part of a phrase or interrupt it mid-word', () {
    final c = note('**uma bela tarde**');
    c.selection = const TextSelection(baseOffset: 4, extentOffset: 8);
    c.surround('**');
    expect(c.markdown, '**uma** bela **tarde**');
    c.selection = const TextSelection.collapsed(offset: 2);
    c.surround('**');
    put(c, 'X');
    expect(c.markdown, '**um**X**a** bela **tarde**');
    expect(c.text, 'umXa bela tarde');
  });

  test(
    'Replace and erase whole words without discarding adjacent link targets',
    () {
      final c = note('**rua** [rio](https://exemplo.org/a_(b)) e __céu__');
      c.selection = const TextSelection(baseOffset: 0, extentOffset: 3);
      put(c, 'mar');
      expect(c.markdown, '**mar** [rio](https://exemplo.org/a_(b)) e __céu__');
      c.selection = const TextSelection(baseOffset: 1, extentOffset: 6);
      put(c, '');
      expect(c.text, 'mo e céu');
      expect(c.markdown, '**m**[o](https://exemplo.org/a_(b)) e __céu__');
      c.selection = TextSelection(baseOffset: 0, extentOffset: c.text.length);
      put(c, '');
      expect(c.markdown, '');
    },
  );

  test('Enter in the middle of bold, paste and restore raw selection', () {
    final c = note('**abcd**');
    c.selection = const TextSelection.collapsed(offset: 2);
    put(c, '\n');
    expect(c.markdown, '**ab**\n**cd**');
    expect(c.text, 'ab\ncd');
    c.selection = TextSelection.collapsed(offset: c.text.length);
    put(c, ' e **um** [rio](https://example.org).');
    expect(c.text, 'ab\ncd e um rio.');
    expect(c.selection.extentOffset, c.text.length);
    c.selection = const TextSelection(baseOffset: 11, extentOffset: 14);
    c.showMarkdown = true;
    expect(c.selection.textInside(c.text), 'rio');
    c.showMarkdown = false;
    expect(c.selection.textInside(c.text), 'rio');
  });

  final field = find.byKey(const ValueKey('body'));
  Future<void> ctrl(WidgetTester t, LogicalKeyboardKey key) async {
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendKeyEvent(key);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await t.pump();
  }

  testWidgets(
    'Arrow, shift, delete and backspace act on visible characters only',
    (t) async {
      final db = await example();
      db.prefs['showMarkdown'] = 'no';
      db.note['body'] = '**Bold** [ab](https://test.org) *fim*';
      await t.pumpWidget(Folio(db));
      await t.pumpAndSettle();
      await t.showKeyboard(field);
      final c = t.widget<TextField>(field).controller! as Manuscript;
      expect(c.text, 'Bold ab fim');
      c.selection = const TextSelection.collapsed(offset: 3);
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      expect(c.selection.extentOffset, 4);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      expect(c.selection.extentOffset, 5);
      await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      expect(c.selection.textInside(c.text), 'a');
      await t.sendKeyEvent(LogicalKeyboardKey.delete);
      await t.pump();
      expect(c.markdown, '**Bold** [b](https://test.org) *fim*');
      c.selection = const TextSelection.collapsed(offset: 4);
      await t.sendKeyEvent(LogicalKeyboardKey.backspace);
      await t.pump();
      expect(db.note['body'], '**Bol** [b](https://test.org) *fim*');
      await t.pump(const Duration(seconds: 1));
    },
  );

  testWidgets(
    'Ctrl+B, IME composition, toolbar, style-only undo and autosave',
    (t) async {
      final db = await example();
      db.prefs['showMarkdown'] = 'no';
      db.note['body'] = '';
      await t.pumpWidget(Folio(db));
      await t.pumpAndSettle();
      await t.showKeyboard(field);
      final c = t.widget<TextField>(field).controller! as Manuscript;
      await ctrl(t, LogicalKeyboardKey.keyB);
      expect(c.active('**'), true);
      expect(db.note['body'], '');
      for (final word in ['a', 'aç', 'ação']) {
        t.testTextInput.updateEditingValue(
          TextEditingValue(
            text: word,
            selection: TextSelection.collapsed(offset: word.length),
            composing: TextRange(start: 0, end: word.length),
          ),
        );
        await t.pump();
        expect(c.text, word);
        expect(c.value.composing.textInside(c.text), word);
        expect(c.markdown, '**' + word + '**');
      }
      await ctrl(t, LogicalKeyboardKey.keyB);
      expect(c.active('**'), false);
      put(c, ' livre');
      expect(c.markdown, '**ação** livre');
      c.selection = const TextSelection(baseOffset: 0, extentOffset: 4);
      await t.pump();
      await t.tap(find.byTooltip('Negrito'));
      await t.pump();
      expect(c.markdown, 'ação livre');
      await ctrl(t, LogicalKeyboardKey.keyZ);
      expect(c.markdown, '**ação** livre');
      await t.tap(find.byTooltip('Refazer'));
      await t.pump(const Duration(seconds: 1));
      expect(db.note['body'], 'ação livre');
      expect(db.dirty, false);
    },
  );

  testWidgets('Review and corrections map source offsets to visible words', (
    t,
  ) async {
    final db = await example();
    db.prefs['showMarkdown'] = 'no';
    db.note['body'] = '# Céu\n**Clara** e [Clara](https://exemplo.org).';
    await t.pumpWidget(Folio(db));
    await t.pumpAndSettle();
    final c = t.widget<TextField>(field).controller! as Manuscript;
    await t.tap(find.byTooltip('Repetições'));
    await t.pumpAndSettle();
    for (final at in [4, 12]) {
      await t.tap(find.text('clara × 2'));
      await t.pumpAndSettle();
      expect(c.selection.start, at);
      expect(c.selection.textInside(c.text), 'Clara');
    }
    final at = c.markdown.lastIndexOf('Clara');
    c.correct(TextRange(start: at, end: at + 5), 'Ana');
    expect(c.text, 'Céu\nClara e Ana.');
    expect(c.markdown, '# Céu\n**Clara** e [Ana](https://exemplo.org).');
    expect(c.selection.extentOffset, 15);
    await t.pump(const Duration(seconds: 1));
  });

  test(
    'Selection across underline markers and links preserves the visible text',
    () {
      final c = note('__Brisa__ e [**água**](https://x.org/a_(b))');
      c.selection = const TextSelection(baseOffset: 1, extentOffset: 3);
      c.surround('**');
      expect(c.text, 'Brisa e água');
      expect(c.markdown, contains('[**água**](https://x.org/a_(b))'));
      c.selection = const TextSelection.collapsed(offset: 10);
      put(c, 'X');
      expect(c.text, 'Brisa e ágXua');
      expect(c.markdown, contains('[**ágXua**](https://x.org/a_(b))'));
    },
  );

  test(
    'Selection, indentation and body edits keep other lines byte-for-byte',
    () {
      const original =
          '> Uma frase\n\n# Heading\n**bold**\n```dart\n**raw**\n```';
      final c = note(original);
      c.selection = const TextSelection.collapsed(offset: 0);
      put(c, ' ');
      expect(c.text, startsWith(' Uma frase'));
      expect(c.markdown, '> ' + ' ' + original.substring(2));
      c.selection = const TextSelection(baseOffset: 1, extentOffset: 4);
      c.surround('~~');
      expect(c.markdown, startsWith('>  ~~Uma~~ frase'));
      expect(c.markdown, endsWith(original.substring(original.indexOf('\n'))));
      expect(c.text, endsWith('Heading\nbold\n\n**raw**\n'));
    },
  );

  test(
    'All four-character combinations of bold, italic and strike round trip',
    () {
      const toggles = ['**', '*', '~~'];
      for (var pattern = 0; pattern < 4096; pattern++) {
        final c = Manuscript('')..showMarkdown = false;
        c.selection = const TextSelection.collapsed(offset: 0);
        int last = 0;
        for (int pos = 0; pos < 4; pos++) {
          final mode = (pattern >> (pos * 3)) & 7;
          for (final (i, marker) in toggles.indexed) {
            if ((last ^ mode) & (1 << i) != 0) c.surround(marker);
          }
          last = mode;
          put(c, 'abcd'[pos]);
        }
        expect(c.text, 'abcd', reason: c.markdown);
        var actual = 0;
        for (int k = 0; k < 4; k++) {
          c.selection = TextSelection(baseOffset: k, extentOffset: k + 1);
          for (final (i, marker) in toggles.indexed) {
            if (c.active(marker)) actual |= 1 << (k * 3 + i);
          }
        }
        expect(actual, pattern, reason: c.markdown);
        c.dispose();
      }
    },
  );

  testWidgets(
    'Manual closing markers, right arrow and space do not expose markup to the keyboard',
    (t) async {
      final db = await example();
      db.prefs['showMarkdown'] = 'no';
      db.note['body'] = '';
      await t.pumpWidget(Folio(db));
      await t.pumpAndSettle();
      await t.showKeyboard(field);
      final c = t.widget<TextField>(field).controller! as Manuscript;
      for (final letter in '**Bold**'.split('')) {
        final next = c.text + letter;
        t.testTextInput.updateEditingValue(
          TextEditingValue(
            text: next,
            selection: TextSelection.collapsed(offset: next.length),
          ),
        );
        await t.pump();
      }
      expect(c.text, 'Bold');
      expect(t.testTextInput.editingState!['text'], 'Bold');
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pump();
      expect(c.selection.extentOffset, 4);
      t.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'Bold ',
          selection: TextSelection.collapsed(offset: 5),
        ),
      );
      await t.pump();
      expect(db.note['body'], '**Bold** ');
      expect(c.text, 'Bold ');
      await ctrl(t, LogicalKeyboardKey.keyA);
      expect(c.selection.textInside(c.text), 'Bold ');
      await t.pump(const Duration(seconds: 1));
    },
  );

  testWidgets(
    'Copy and cut expose only visible text, then undo restores the original Markdown',
    (t) async {
      String? clipboard;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData')
          clipboard = call.arguments['text'];
        if (call.method == 'Clipboard.getData') return {'text': clipboard};
        if (call.method == 'Clipboard.hasStrings')
          return {'value': clipboard != null};
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      const source = '**Lua** e [mar](https://example.org).';
      final db = await example();
      db.prefs['showMarkdown'] = 'no';
      db.note['body'] = source;
      await t.pumpWidget(Folio(db));
      await t.pumpAndSettle();
      await t.showKeyboard(field);
      await ctrl(t, LogicalKeyboardKey.keyA);
      await ctrl(t, LogicalKeyboardKey.keyC);
      expect(clipboard, 'Lua e mar.');
      await ctrl(t, LogicalKeyboardKey.keyX);
      expect(db.note['body'], '');
      await ctrl(t, LogicalKeyboardKey.keyZ);
      expect(db.note['body'], source);
      await t.pump(const Duration(seconds: 1));
    },
  );

  testWidgets(
    'Link toolbar uses a dialog instead of an invisible URL placeholder',
    (t) async {
      final db = await example();
      db.prefs['showMarkdown'] = 'no';
      db.note['body'] = 'um rio';
      await t.pumpWidget(Folio(db));
      await t.pumpAndSettle();
      await t.showKeyboard(field);
      final c = t.widget<TextField>(field).controller! as Manuscript;
      c.selection = const TextSelection(baseOffset: 3, extentOffset: 6);
      await t.pump();
      await t.tap(find.byTooltip('Link'));
      await t.pumpAndSettle();
      expect(find.text('Endereço do link'), findsOneWidget);
      await t.enterText(find.byType(TextFormField), 'https://exemplo.org');
      await t.tap(find.text('Confirmar'));
      await t.pumpAndSettle();
      expect(c.text, 'um rio');
      expect(db.note['body'], 'um [rio](https://exemplo.org)');
      await t.tap(find.byTooltip('Link'));
      await t.pumpAndSettle();
      expect(db.note['body'], 'um rio');
      await t.pump(const Duration(seconds: 1));
    },
  );
}
