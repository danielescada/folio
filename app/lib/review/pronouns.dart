part of 'review.dart';

// This is a conservative ambiguity check, not a general coreference model.
// Count potential people, not every noun between a name and a pronoun.
typedef _Person = ({String key, bool? female, bool plural});

final _femaleRoles = [
  _list(
    'mulher menina garota moça senhora mãe filha irmã tia prima avó neta esposa amiga rainha princesa vizinha aluna professora médica escritora autora atriz enfermeira namorada',
  ),
  _list(
    'woman women girl lady mother mom mum daughter sister aunt grandmother grandma wife wives queen princess girlfriend actress bride',
  ),
];
final _maleRoles = [
  _list(
    'homem menino garoto rapaz senhor pai filho irmão tio primo avô neto marido amigo rei príncipe vizinho aluno professor médico escritor autor ator enfermeiro namorado',
  ),
  _list(
    'man men boy gentleman gentlemen father dad son brother uncle grandfather grandpa husband king prince boyfriend groom',
  ),
];
final _neutralRoles = [
  _list(
    'criança pessoa jovem estudante colega gerente cliente paciente policial',
  ),
  _list(
    'person people child children friend teacher student cousin sibling neighbor neighbour doctor nurse officer writer author parent partner stranger guest',
  ),
];

// The English model rarely supplies gender on names. These hints only rule
// out competing readings, never flag an unknown name as a mismatch.
final _femaleNames = _list(
  'ana anna anne maria mary marie joana julia júlia helena clara luísa luisa sofia beatriz laura alice jane emma emily sarah sara elizabeth lucy kate carol susan sophia',
);
final _maleNames = _list(
  'joão joao josé jose pedro paulo carlos miguel ricardo luís luis rafael bruno john james tom peter paul bob mark david michael jack daniel george robert william henry ben charles',
);

_Person? _person(List<Token> ts, int i, UdWord? w, bool pt) {
  final t = ts[i], key = t.key;
  final lang = pt ? 0 : 1;
  if (_pronouns[lang].contains(key) ||
      _lex[lang][0].contains(key) ||
      _adverbs[lang].contains(key) ||
      _conjunctions[lang].contains(key) ||
      w?.relation == 'appos')
    return null;
  final irregular = pt ? _ptNouns[key] : null;
  final base = irregular?.$1 ?? key;
  final femaleRole = _known(base, _femaleRoles[lang]);
  final maleRole = _known(base, _maleRoles[lang]);
  final role = femaleRole || maleRole || _known(base, _neutralRoles[lang]);
  final knownName =
      t.capitalized && (_femaleNames.contains(key) || _maleNames.contains(key));
  final name =
      knownName ||
      (w != null
          ? w.pos == 'PROPN' &&
                !const {
                  'flat',
                  'flat:name',
                  'compound',
                  'appos',
                }.contains(w.relation)
          : t.capitalized &&
                !_verb(key, pt) &&
                !_noun(key, lang) &&
                !_adjective(key, lang));
  if (!role && !name) return null;
  // A location after a locative preposition is weak evidence for a person.
  if (name &&
      i > 0 &&
      (pt
              ? const {'em', 'no', 'na', 'perto', 'desde'}
              : const {'in', 'near', 'at', 'from'})
          .contains(ts[i - 1].key))
    return null;
  // Count a multi-word name once, even when the tagger splits it.
  if (name &&
      i > 0 &&
      ts[i - 1].capitalized &&
      !_lex[lang][0].contains(ts[i - 1].key) &&
      !_pronouns[lang].contains(ts[i - 1].key) &&
      !_conjunctions[lang].contains(ts[i - 1].key))
    return null;
  final female = femaleRole || _femaleNames.contains(key)
      ? true
      : maleRole || _maleNames.contains(key)
      ? false
      : (w?.features.contains('Gender=Fem') ?? false)
      ? true
      : (w?.features.contains('Gender=Masc') ?? false)
      ? false
      : null;
  final plural =
      w?.plural == true ||
      irregular?.$3 == true ||
      role &&
          (key.endsWith('s') ||
              const {
                'men',
                'women',
                'children',
                'people',
                'gentlemen',
              }.contains(key));
  return (key: key, female: female, plural: plural);
}

final _impersonalIt = RegExp(
  r"^(?:(?:rain|snow|hail)(?:s|ed|ing)?|drizzl(?:e|es|ed|ing)|seems?|seemed|appears?|appeared|looks?|looked|sounds?|sounded|feels?|felt|takes?|took|matters?|means?|happens?|happened|turns?|turned|time|noon|midnight|morning|night|evening|late|early|hot|warm|cold|cool|sunny|windy|dark|bright|cloudy|quiet|clear|obvious|important|possible|impossible|necessary|easy|hard|difficult|likely|true|wrong|right|better|best|o'clock)$",
);

List<Finding> _loosePronouns(String text, bool pt, UdDocument? doc) {
  final personal = pt
      ? const {'ele', 'ela', 'eles', 'elas'}
      : const {'he', 'she', 'they', 'it', 'him', 'her', 'them'};
  final demonstratives = pt
      ? const {'isso', 'isto', 'aquilo'}
      : const {'this', 'that', 'these', 'those'};
  final byRange = <TextRange, UdWord>{
    if (doc != null)
      for (final line in doc)
        for (final w in line) w.range: w,
  };
  final lines = doc == null ? sentences(text) : _modelSentences(text, doc);
  final grouped = <String, Finding>{};
  var previous = <_Person>{};
  var firstSentence = true;
  // After a mention, give the narrator two sentences of context even if
  // the tagger cannot determine the identity or gender of the referent.
  var contextLeft = 0;
  for (final sentence in lines) {
    final ts = sentence.tokens;
    final here = <_Person>{};
    final mentioned = <String>{};
    var hasNoun = false;
    for (final (i, t) in ts.indexed) {
      final w = byRange[t.range];
      final key = t.key;
      final vague = demonstratives.contains(key);
      if (!vague && !personal.contains(key)) {
        final person = _person(ts, i, w, pt);
        if (person != null) here.add(person);
        hasNoun =
            hasNoun ||
            person != null ||
            (w?.nominal ?? _classify(ts, i, pt).contains(WordClass.noun));
        continue;
      }
      if (w != null &&
          (w.pos != 'PRON' ||
              w.relation == 'expl' ||
              w.relation == 'nmod:poss' ||
              w.relation == 'det'))
        continue;
      final next = i + 1 < ts.length ? ts[i + 1].key : '';
      if (w == null &&
          !pt &&
          key == 'her' &&
          next.isNotEmpty &&
          !_verb(next, pt))
        continue;
      if (key == 'it' &&
          ts.skip(i + 1).take(5).any((t) => _impersonalIt.hasMatch(t.key)))
        continue;

      // A demonstrative can refer to a whole event. Only flag an unanchored
      // opening, never a determiner, relative clause or an introductory "it".
      final opening =
          i == 0 && (vague || key == 'it' ? firstSentence : contextLeft == 0);
      if (vague &&
          (!opening ||
              (w == null ? !_verb(next, pt) && next.isNotEmpty : !w.subject)))
        continue;
      if (opening &&
          !pt &&
          key == 'it' &&
          (next.isEmpty ||
              const {
                'is',
                'was',
                'would',
                'has',
                'had',
                'will',
                'can',
                'must',
              }.contains(next)))
        continue;

      final many = const {'eles', 'elas', 'they', 'them'}.contains(key);
      final female = const {'ela', 'elas', 'she', 'her'}.contains(key);
      if (!mentioned.add(key) && here.isEmpty) continue;
      final nearby = here.isNotEmpty ? here : previous;
      final ambiguous =
          !vague &&
          key != 'it' &&
          nearby
                  .where(
                    (p) =>
                        p.plural == many &&
                        (key == 'they' ||
                            key == 'them' ||
                            p.female == null ||
                            p.female == female),
                  )
                  .map((p) => p.key)
                  .toSet()
                  .length >
              1;
      if (!opening && !ambiguous) continue;
      final result = grouped.putIfAbsent(
        key,
        () => Finding(
          key,
          tone: Issue.loose.index,
          note: pt
              ? 'Está claro a quem ou a que este pronome se refere?'
              : 'Is it clear who or what this pronoun refers to?',
        ),
      );
      result.ranges.add(t.range);
    }
    firstSentence = false;
    if (hasNoun || mentioned.isNotEmpty) {
      contextLeft = 2;
    } else if (contextLeft > 0) {
      contextLeft--;
    }
    previous = here;
  }
  return grouped.values.toList();
}
