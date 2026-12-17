part of 'review.dart';

final _feminine = _list(
  'casa menina mulher criança folha história carta pessoa vida voz rua ideia janela porta palavra nota sala página gata noite mãe cidade escola professora aluna amiga coisa árvore flor cadeira mesa frase tarde maçã mão foto viagem cor água luz',
);
final _masculine = _list(
  'livro menino homem gato cachorro texto carro dia tempo problema amigo conto capítulo olho pai papel rio cão autor escritor aluno professor jardim mundo quarto sol céu coração caminho ano lugar barco sonho trabalho',
);
const _irregularPlurals = {
  'homem': 'homens',
  'mulher': 'mulheres',
  'cão': 'cães',
  'coração': 'corações',
  'papel': 'papéis',
  'animal': 'animais',
  'flor': 'flores',
  'voz': 'vozes',
  'luz': 'luzes',
  'cor': 'cores',
  'autor': 'autores',
  'professor': 'professores',
  'escritor': 'escritores',
  'jardim': 'jardins',
  'viagem': 'viagens',
  'mãe': 'mães',
  'mão': 'mãos',
  'feliz': 'felizes',
  'azul': 'azuis',
  'difícil': 'difíceis',
  'fácil': 'fáceis',
};
String _plural(String base) => _irregularPlurals[base] ?? base + 's';
final _ptNouns = <String, (String, bool, bool)>{
  for (final base in {..._feminine, ..._masculine})
    for (final plural in [false, true])
      (plural ? _plural(base) : base): (base, _feminine.contains(base), plural),
};
final _ptAdjectives = <String, List<String>>{
  for (final base in _list(
    'bonito pequeno grande novo alto baixo longo curto velho lindo branco preto vermelho amarelo rápido lento cansado pronto cheio vazio escuro frio quente aberto fechado calmo claro triste feliz bom azul verde forte quieto diferente importante difícil fácil certo errado belo molhado',
  ))
    for (final forms in [
      [
        base,
        base == 'bom'
            ? 'boa'
            : base.endsWith('o')
            ? base.substring(0, base.length - 1) + 'a'
            : base,
      ],
    ])
      for (final word in forms)
        for (final key in [word, _plural(word)]) key: forms,
};
final _ptSubjects = {
  'eu': 0,
  'ele': 1,
  'ela': 1,
  'você': 1,
  'nós': 2,
  'vocês': 3,
  'eles': 3,
  'elas': 3,
  'gente': 1,
};
final _enSubjects = {
  'i': 0,
  'he': 1,
  'she': 1,
  'it': 1,
  'this': 1,
  'that': 1,
  'you': 2,
  'we': 2,
  'they': 2,
  'these': 2,
  'those': 2,
};
final _space = RegExp(r'^(?:[ \t]+|[ \t]*\r?\n[ \t]*)$');
final _extraSpace = RegExp(
  r'(?<![\p{L}\p{M}])([\p{L}\p{M}]+)[ \t]+([,;:!?])',
  unicode: true,
);

String _caseLike(String source, String replacement) {
  if (source.toUpperCase() == source && source.length > 1)
    return replacement.toUpperCase();
  return source[0].toUpperCase() == source[0]
      ? replacement[0].toUpperCase() + replacement.substring(1)
      : replacement;
}

List<Finding> grammar(String text, bool pt, {UdDocument? syntax}) {
  final results = <Finding>[];
  void suggest(TextRange range, String why, String change) {
    final original = range.textInside(text);
    final replacement = _caseLike(original, change);
    if (original == replacement) return;
    results.add(
      Finding(original, tone: 1, note: why, suggestions: [replacement])
        ..ranges.add(range),
    );
  }

  final governed = syntax == null
      ? const <int>{}
      : _agreement(text, syntax, pt, suggest);
  for (final s in sentences(text)) {
    final tokens = s.tokens;
    for (var i = 0; i < tokens.length - 1; i++) {
      final a = tokens[i], b = tokens[i + 1], w = a.key, next = b.key;
      if (!_space.hasMatch(text.substring(a.end, b.start))) continue;
      final pair = TextRange(start: a.start, end: b.end);
      if (w == next &&
          !const {'had', 'that', 'que', 'como', 'very', 'muito'}.contains(w)) {
        suggest(
          pair,
          pt
              ? 'Palavra repetida em sequência.'
              : 'The same word appears twice.',
          a.raw,
        );
        continue;
      }
      if (pt) {
        final noun = _ptNouns[next];
        if (_lex[0][0].contains(w) && noun != null) {
          final (_, female, many) = noun;
          final article = w.startsWith('u')
              ? (female ? 'uma' : 'um')
              : (female ? 'a' : 'o');
          final expected = many
              ? (article == 'um' ? 'uns' : article + 's')
              : article;
          if (w != expected) {
            final adjusted = w.endsWith('s') && !many;
            final det = adjusted
                ? (article == 'um' ? 'uns' : article + 's')
                : expected;
            final form = adjusted ? _plural(next) : b.raw;
            suggest(
              pair,
              'Confira o gênero e o número do artigo e do substantivo.',
              '$det $form',
            );
          }
        }
        final current = _ptNouns[w];
        final agreement =
            current ??
            switch (w) {
              'ela' ||
              'elas' ||
              'ele' ||
              'eles' => (w, w.startsWith('ela'), w.endsWith('s')),
              _ => null,
            };
        final linking = const {
          'é',
          'são',
          'está',
          'estão',
          'estava',
          'estavam',
          'era',
          'eram',
          'ficou',
          'ficaram',
        }.contains(next);
        final target =
            linking &&
                i + 2 < tokens.length &&
                _space.hasMatch(text.substring(b.end, tokens[i + 2].start))
            ? tokens[i + 2]
            : b;
        final adjective = _ptAdjectives[target.key];
        if (!governed.contains(target.start) &&
            agreement != null &&
            adjective != null &&
            (linking || current != null)) {
          final base = adjective[agreement.$2 ? 1 : 0];
          final expected = agreement.$3 ? _plural(base) : base;
          if (target.key != expected)
            suggest(
              target.range,
              'O adjetivo deve concordar com “' + a.raw + '”.',
              expected,
            );
        }
        final person =
            _ptSubjects[w] ??
            (current == null
                ? null
                : current.$3
                ? 3
                : 1);
        final form = _ptForms[next];
        if (!governed.contains(b.start) &&
            person != null &&
            form != null &&
            form[person] != next &&
            !_noun(next, 0) &&
            !(i > 0 && tokens[i - 1].key == 'e')) {
          suggest(
            b.range,
            'Confira a concordância do verbo com “' + a.raw + '”.',
            form[person],
          );
        }
        if (w == 'para' &&
            next == 'mim' &&
            i + 2 < tokens.length &&
            _ptVerbs.contains(tokens[i + 2].key) &&
            tokens[i + 2].key.endsWith('r')) {
          suggest(pair, 'Use “eu” como sujeito do infinitivo.', 'para eu');
        }
        if ((w == 'fazem' || w == 'haviam') &&
            (const {
              'muitos',
              'vários',
              'dois',
              'três',
              'anos',
              'meses',
              'dias',
              'pessoas',
              'alguns',
            }.contains(next))) {
          if (w == 'haviam' ||
              const {'anos', 'meses', 'dias'}.contains(next) ||
              i + 2 < tokens.length &&
                  const {'anos', 'meses', 'dias'}.contains(tokens[i + 2].key)) {
            suggest(
              a.range,
              'Em caso de tempo decorrido ou existência, use o verbo impessoal no singular.',
              w == 'fazem' ? 'faz' : 'havia',
            );
          }
        }
      } else {
        if (const {'these', 'those', 'this', 'that'}.contains(w) &&
            _noun(next, 1) &&
            !_verb(next, false)) {
          final plural =
              next.endsWith('s') ||
              const {
                'men',
                'women',
                'children',
                'people',
                'mice',
              }.contains(next);
          if (plural != (w == 'these' || w == 'those')) {
            final expected = w == 'these' || w == 'this'
                ? (plural ? 'these' : 'this')
                : (plural ? 'those' : 'that');
            suggest(
              a.range,
              'Check the number of the noun after the demonstrative.',
              expected,
            );
          }
        }
        final subject =
            _enSubjects[w] ??
            (_noun(w, 1) && !_verb(w, false)
                ? (w.endsWith('s') ||
                          const {
                            'children',
                            'people',
                            'men',
                            'women',
                            'mice',
                          }.contains(w)
                      ? 2
                      : 1)
                : null);
        final form = _enForms[next];
        final inverted =
            i > 0 && _baseAuxiliaries.contains(tokens[i - 1].key) ||
            i > 1 &&
                _lex[1][0].contains(tokens[i - 1].key) &&
                _baseAuxiliaries.contains(tokens[i - 2].key);
        if (!governed.contains(b.start) &&
            !inverted &&
            subject != null &&
            form != null &&
            !(i > 0 && tokens[i - 1].key == 'and')) {
          final expected = form[form.length == 2 && subject == 2 ? 0 : subject];
          if (next != expected &&
              !(form.first == 'be' ||
                  (i > 0 && tokens[i - 1].key == 'if' && next == 'were'))) {
            suggest(
              b.range,
              'Check that the verb agrees with “' + a.raw + '”.',
              expected,
            );
          }
        }
        if (!governed.contains(b.start) &&
            subject != null &&
            (next == "don't" && subject == 1 ||
                next == "doesn't" && subject != 1)) {
          suggest(
            b.range,
            'Check subject–verb agreement.',
            subject == 1 ? "doesn't" : "don't",
          );
        }
        if ((w == 'a' || w == 'an') && !b.raw.startsWith(RegExp('[A-Z]'))) {
          final vowel =
              RegExp(r'^(?:[aeiou]|hour|honest|honou?r|heir)').hasMatch(next) &&
              !RegExp(
                r'^(?:uni[vtfcql]|us[eu]|user|one\b|once\b|eu|ufo|ukulele)',
              ).hasMatch(next);
          if (vowel != (w == 'an'))
            suggest(
              a.range,
              'Choose the article by the sound of the next word.',
              vowel ? 'an' : 'a',
            );
        }
        if (!governed.contains(b.start) &&
            (w == 'did' ||
                w == "didn't" ||
                w == 'does' ||
                w == "doesn't" ||
                w == 'can' ||
                w == 'will') &&
            form != null &&
            form.length == 2 &&
            next == form[1]) {
          suggest(
            b.range,
            'Use the base form after “' + a.raw + '”.',
            form.first,
          );
        }
      }
    }
  }
  for (final m in _extraSpace.allMatches(text)) {
    final r = TextRange(start: m.start, end: m.end);
    suggest(
      r,
      pt
          ? 'Retire o espaço antes da pontuação.'
          : 'Remove the space before punctuation.',
      m[1]! + m[2]!,
    );
  }
  final phrases = pt
      ? {
          'há muito tempo atrás': 'há muito tempo',
          'subir para cima': 'subir',
          'descer para baixo': 'descer',
          'entrar para dentro': 'entrar',
          'sair para fora': 'sair',
          'na minha opinião pessoal': 'na minha opinião',
          'a nível de': 'em termos de',
          'com o objetivo de': 'para',
          'devido ao fato de que': 'porque',
        }
      : {
          'in order to': 'to',
          'due to the fact that': 'because',
          'at this point in time': 'now',
          'in spite of the fact that': 'although',
          'the reason is because': 'the reason is that',
          'return back': 'return',
          'more better': 'better',
          'could of': 'could have',
          'should of': 'should have',
          'would of': 'would have',
        };
  for (final m in _pattern(phrases.keys.join('|')).allMatches(text)) {
    suggest(
      TextRange(start: m.start, end: m.end),
      pt
          ? 'Considere uma construção mais direta.'
          : 'Consider a simpler construction.',
      phrases[m[0]!.toLowerCase()]!,
    );
  }
  results.sort((a, b) => a.ranges.first.start.compareTo(b.ranges.first.start));
  return results;
}
