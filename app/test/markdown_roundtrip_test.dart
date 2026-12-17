import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:writer/editor/manuscript.dart';

void main() {
  test('Emphasis and editing never introduce visible punctuation', () {
    final rnd = Random(10577);

    for (int i = 0; i < 900; i++) {
      final c = Manuscript(
        [
          'Lua. Sol e mar.',
          '**O dia** era *bom*.',
          'Um [rio azul](https://local.invalid) e sal.',
          '__Água__ de _coco_.',
          '*Pão* com **café**.',
          'Ação. Sol.\nUm rio.\nOutra vez.',
          '🪴 O dia é belo.',
          '**Um *dois* três**.',
          '~Olá~ [**lua**](https://local.invalid) e mar.',
          '9 * 3 = 27. É ~ isso.',
          '[Mar](https://exemplo.invalid) + (céu) e a_b.',
          'É 3 * 3 e _sol_.',
          '\\*frase\\* comum',
          '~~Sim~~ *agora*',
          'texto [] _sol_ .',
          'Uma `linha`.',
        ][i % 16],
      )..showMarkdown = false;
      for (int k = 0; k < 35; k++) {
        final prev = c.text;
        final md = c.markdown;
        final splits = <int>[0];
        for (final ch in prev.characters) {
          splits.add(splits.last + ch.length);
        }
        final a = rnd.nextInt(splits.length), b = rnd.nextInt(splits.length);
        var x = splits[min(a, b)], y = splits[max(a, b)];
        final op = rnd.nextInt(9);
        if (op >= 5 && op != 8) y = x;
        c.selection = TextSelection(baseOffset: x, extentOffset: y);
        String expected = prev, action = '';
        if (op < 5) {
          if (x == y) continue;
          action = ['**', '*', '~~'][op % 3];
          c.surround(action);
        } else {
          action = op == 8
              ? ''
              : ['.', 'ç', ' ', '🧡', '—', 'e', 'é'][rnd.nextInt(7)];
          expected = prev.replaceRange(x, y, action);
          c.value = TextEditingValue(
            text: expected,
            selection: TextSelection.collapsed(offset: x + action.length),
          );
        }

        final reason = '$md → ${c.markdown} (operation $action at $x..$y)';
        expect(c.text, expected, reason: reason);
        expect(
          c.selection.end,
          lessThanOrEqualTo(c.text.length),
          reason: reason,
        );
        if (k % 5 == 0) {
          final source = c.markdown;
          c.showMarkdown = true;
          expect(c.text, source);
          c.showMarkdown = false;
          expect(c.text, expected, reason: reason);
        }
      }
      c.dispose();
    }
  });
}
