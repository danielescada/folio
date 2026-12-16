part of 'review.dart';

// Universal Dependencies uses 1-based sentence-local indices and 0 for
// the root. Keep syntactic words distinct even when they share a spelling.
UdWord? _head(UdSentence line, UdWord w) =>
    w.head > 0 && w.head <= line.length ? line[w.head - 1] : null;

// In the Bosque model "Eu canto" can have the same noun tag as "o canto".
// Require an explicit personal subject and a known matching conjugation.
bool _personalVerb(UdSentence line, UdWord w) {
  if (w.id < 2 || w.verbal) return false;
  final prev = line[w.id - 2];
  final person = _ptSubjects[prev.key];
  return person != null &&
      prev.pos == 'PRON' &&
      _ptForms[w.key]?[person] == w.key;
}

WordClass? _pos(UdSentence line, UdWord w, bool pt) {
  if (pt && _personalVerb(line, w)) return WordClass.verb;
  if (pt &&
      const {'o', 'a', 'os', 'as'}.contains(w.key) &&
      w.id < line.length) {
    final next = line[w.id];
    if (next.verbal &&
        _ptForms.containsKey(next.key) &&
        !next.key.endsWith('r') &&
        !next.features.contains('VerbForm=Inf'))
      return WordClass.pronoun;
  }
  return switch (w.pos) {
    'NOUN' || 'PROPN' => WordClass.noun,
    'PRON' => WordClass.pronoun,
    'VERB' || 'AUX' => WordClass.verb,
    'ADV' => WordClass.adverb,
    'ADJ' => WordClass.adjective,
    'SCONJ' || 'CCONJ' => WordClass.conjunction,
    'DET'
        when w.features.contains('PronType=Art') ||
            _lex[pt ? 0 : 1][0].contains(w.key) =>
      WordClass.article,
    'DET' when _pronouns[pt ? 0 : 1].contains(w.key) => WordClass.pronoun,
    _ => null,
  };
}

List<Finding> _classified(
  String text,
  UdDocument doc,
  bool pt,
  Set<WordClass> selected,
) {
  final groups = <Object, Finding>{};
  for (final line in doc) {
    final alone = line.where((w) => w.pos != 'PUNCT').length == 1;
    for (final w in line) {
      final source = w.range.textInside(text);
      final pos = _pos(line, w, pt);
      final tags = <WordClass>{if (pos != null) pos};
      if (alone) {
        final match = words.firstMatch(source);
        if (match != null) tags.addAll(_classify([Token(match)], 0, pt));
      }
      for (final tag in tags) {
        if (selected.contains(tag))
          _collect(groups, source.toLowerCase(), w.range, tone: tag.index);
      }
    }
  }
  return groups.values.toList();
}

Map<TextRange, String> _lemmas(UdDocument doc, bool pt) {
  final result = <TextRange, String>{};
  for (final line in doc) {
    for (final w in line) {
      if (pt && _pos(line, w, pt) == WordClass.verb) {
        // Initialize the conjugation index before reading its infinitives.
        if (_ptForms.containsKey(w.key) || _ptVerbs.contains(w.key)) {
          final known = _ptInfinitive[w.key];
          if (known != null) {
            result[w.range] = known;
            continue;
          }
        }
      }
      if (!const {'NOUN', 'VERB', 'ADJ', 'AUX'}.contains(w.pos) ||
          w.lemma.isEmpty ||
          w.lemma == '_' ||
          w.lemma.contains(' '))
        continue;
      if (pt && _personalVerb(line, w)) continue;
      result[w.range] = w.lemma.toLowerCase();
    }
  }
  return result;
}

// Use the model's sentence boundaries but count each surface word only
// once, so contractions have the same count as in the editor footer.
List<Sentence> _modelSentences(String text, UdDocument doc) {
  final results = <Sentence>[];
  final matches = words.allMatches(text).iterator;
  var more = matches.moveNext();
  for (final line in doc) {
    final end = line.last.range.end;
    final tokens = <Token>[];
    while (more && matches.current.start < end) {
      if (matches.current.end > line.first.range.start)
        tokens.add(Token(matches.current));
      more = matches.moveNext();
    }
    if (tokens.isNotEmpty) results.add(Sentence(tokens, end));
  }
  return results;
}

// A coordination may be two nsubj edges or one nsubj with a conj child.
// In short Portuguese dialogue the first pronoun can also be the root.
// Only an explicit additive conjunction licenses a plural correction.
List<UdWord> _subjects(UdSentence line, UdWord subject, UdWord predicate) {
  final group = <UdWord>[subject];
  for (final w in line) {
    if (w == subject || w.id >= predicate.id || !(w.nominal || w.pos == 'PRON'))
      continue;
    if (w.subject && w.head == subject.head ||
        w.head == subject.id && w.relation == 'conj' ||
        w.id == predicate.head &&
            predicate.relation == 'conj' &&
            w.id < subject.id &&
            line[subject.id - 2].pos == 'CCONJ') {
      group.add(w);
    }
  }
  return group..sort((a, b) => a.id.compareTo(b.id));
}

bool? _feminineSubject(UdSentence line, UdWord subject) {
  if (const {'ela', 'elas'}.contains(subject.key)) return true;
  if (const {'ele', 'eles'}.contains(subject.key)) return false;
  if (!subject.nominal) return null;
  final known = _ptNouns[subject.key];
  if (known != null) return known.$2;
  final article = line
      .where(
        (w) =>
            w.head == subject.id &&
            w.relation == 'det' &&
            w.features.contains('PronType=Art'),
      )
      .firstOrNull;
  final features = (article ?? subject).features;
  if (features.contains('Gender=Fem')) return true;
  if (features.contains('Gender=Masc')) return false;
  return null;
}

const _baseAuxiliaries = {
  'do',
  'does',
  'did',
  'can',
  'could',
  'may',
  'might',
  'must',
  'shall',
  'should',
  'will',
  'would',
};
typedef _Suggest = void Function(TextRange, String, String);

// The auxiliary bears agreement in "Does she write?". The lexical verb
// keeps its base form even when it is immediately after a singular noun.
void _englishAuxiliaries(UdSentence line, Set<int> handled, _Suggest suggest) {
  for (final word in line) {
    if (word.pos == 'NOUN' && word.relation == 'obj' ||
        word.relation == 'xcomp') {
      handled.add(word.range.start);
    }
    if (word.pos != 'AUX') continue;
    final verb = _head(line, word);
    if (verb == null || verb.id <= word.id || !verb.verbal) continue;
    handled.add(verb.range.start);
    final forms = _enForms[verb.key];
    if (!_baseAuxiliaries.contains(word.key) ||
        forms == null ||
        forms.length != 2 ||
        forms[1] != verb.key)
      continue;
    suggest(
      verb.range,
      'Use the base form after “' + word.form + '”.',
      forms.first,
    );
  }
}

Set<int> _agreement(String text, UdDocument doc, bool pt, _Suggest suggest) {
  final handled = <int>{};
  for (final line in doc) {
    if (!pt) _englishAuxiliaries(line, handled, suggest);
    final visited = <int>{};
    for (final subject in line.where((w) => w.subject)) {
      final predicate = _head(line, subject);
      if (predicate == null ||
          !(subject.nominal || subject.pos == 'PRON') ||
          !visited.add(predicate.id))
        continue;
      final auxiliaries = line.where(
        (w) =>
            w.head == predicate.id &&
            (w.relation == 'cop' || w.relation.startsWith('aux')),
      );
      final finite = auxiliaries.firstOrNull ?? predicate;
      if (!finite.verbal ||
          (finite.id <= subject.id && (pt || finite == predicate)))
        continue;
      if (finite.range.textInside(text).toLowerCase() != finite.key) continue;

      final group = _subjects(line, subject, predicate);
      final compound = group.length > 1;
      int? person = pt ? _ptSubjects[subject.key] : _enSubjects[subject.key];
      if (compound) {
        handled.add(finite.range.start);
        handled.add(predicate.range.start);
        final joiners = line.where(
          (w) =>
              w.id > group.first.id && w.id < group.last.id && w.pos == 'CCONJ',
        );
        if (joiners.isEmpty || joiners.any((w) => w.key != (pt ? 'e' : 'and')))
          continue;
        person = pt
            ? (group.any((w) => w.key == 'eu' || w.key == 'nós') ? 2 : 3)
            : 2;
      }
      final known = pt ? _ptNouns[subject.key] : null;
      if (person == null &&
          known == null &&
          (!subject.nominal || !subject.singular && !subject.plural))
        continue;
      final plural = person == null
          ? (known?.$3 ?? subject.plural)
          : person >= 2;
      final name = group
          .map((w) => w.range.textInside(text))
          .join(pt ? ' e ' : ' and ');
      final reason = pt
          ? 'Confira a concordância com o sujeito “' + name + '”.'
          : 'Check agreement with the subject “' + name + '”.';
      final forms = (pt ? _ptForms : _enForms)[finite.key];
      if (forms != null) {
        handled.add(finite.range.start);
        final index = pt
            ? (person ?? (plural ? 3 : 1))
            : (plural ? (forms.length == 2 ? 0 : 2) : person ?? 1);
        final expected = forms[index];
        final subjunctive =
            !pt &&
            finite.key == 'were' &&
            line
                .take(subject.id - 1)
                .any((w) => w.key == 'if' || w.key == 'wish');
        final past =
            !pt && finite.features.contains('Tense=Past') && forms.length == 2;
        if (!subjunctive &&
            !past &&
            expected != finite.key &&
            forms.first != 'be') {
          final next = finite.id < line.length ? line[finite.id] : null;
          if (!pt &&
              next != null &&
              next.key == "n't" &&
              finite.range.end == next.range.start) {
            // Replace the whole contraction, never just "does" in "doesn't".
            if (expected != 'am')
              suggest(
                TextRange(start: finite.range.start, end: next.range.end),
                reason,
                expected + next.range.textInside(text),
              );
          } else {
            suggest(finite.range, reason, expected);
          }
        }
      }
      final passive = auxiliaries.any((w) => w.relation == 'aux:pass');
      if (!pt || auxiliaries.isEmpty || predicate.pos != 'ADJ' && !passive)
        continue;
      final genders = group.map((s) => _feminineSubject(line, s)).toSet();
      if (genders.contains(null) && !genders.contains(false)) continue;
      final female = !genders.contains(false);
      final adj = _ptAdjectives[predicate.key];
      String? base = adj?[female ? 1 : 0];
      if (base == null &&
          (_participle.hasMatch(predicate.key) ||
              passive && RegExp(r'[oa]s?$').hasMatch(predicate.key))) {
        base = predicate.key.replaceFirst(
          RegExp(r'[oa]s?$'),
          female ? 'a' : 'o',
        );
      }
      if (base == null) continue;
      final expected = plural ? _plural(base) : base;
      handled.add(predicate.range.start);
      if (expected != predicate.key) suggest(predicate.range, reason, expected);
    }
  }
  return handled;
}

final _weatherVerb = RegExp(
  r'^(?:(?:rain|hail|snow)(?:s|ed|ing)?|drizzl(?:e|es|ed|ing))$',
);

List<Finding> _syntaxIssues(String text, UdDocument doc, bool pt, Issue issue) {
  final grouped = <Object, Finding>{};
  void add(TextRange range, {String? label, String? note}) {
    final key = range.textInside(text).toLowerCase();
    grouped
        .putIfAbsent((
          key,
          label,
        ), () => Finding(key, tone: issue.index, label: label, note: note))
        .ranges
        .add(range);
  }

  final personal = pt
      ? const {'ele', 'ela', 'eles', 'elas'}
      : const {'he', 'she', 'they', 'it', 'him', 'her', 'them'};
  final vague = pt
      ? const {'isso', 'isto', 'aquilo'}
      : const {'this', 'that', 'these', 'those'};
  var previous = 0;
  for (final line in doc) {
    var candidates = 0;
    for (final w in line) {
      if (issue == Issue.loose) {
        final head = _head(line, w);
        final weather =
            !pt &&
            w.key == 'it' &&
            w.subject &&
            head != null &&
            (_weatherVerb.hasMatch(head.key) ||
                const {
                  'late',
                  'early',
                  'hot',
                  'cold',
                  'sunny',
                  'dark',
                }.contains(head.lemma));
        if (w.pos == 'PRON' &&
            !weather &&
            w.relation != 'expl' &&
            w.relation != 'nmod:poss' &&
            (vague.contains(w.key) ||
                personal.contains(w.key) &&
                    (candidates == 0 ? previous : candidates) != 1)) {
          add(
            w.range,
            note: pt
                ? 'Está claro a quem ou a que este pronome se refere?'
                : 'Is it clear who or what this pronoun refers to?',
          );
        }
        if (w.nominal && w.relation != 'compound' && w.relation != 'flat')
          candidates++;
      } else if (issue == Issue.passive && w.relation == 'aux:pass') {
        final verb = _head(line, w);
        if (verb != null && verb.id > w.id) {
          final first =
              line
                  .where(
                    (a) =>
                        a.head == verb.id && a.id < w.id && a.relation == 'aux',
                  )
                  .firstOrNull ??
              w;
          add(TextRange(start: first.range.start, end: verb.range.end));
        }
      } else if (issue == Issue.svo && w.relation == 'nsubj') {
        final verb = _head(line, w);
        if (verb == null || verb.pos != 'VERB' || verb.id <= w.id) continue;
        final obj = line
            .where(
              (o) => o.head == verb.id && o.relation == 'obj' && o.id > verb.id,
            )
            .firstOrNull;
        if (obj == null) continue;
        add(
          TextRange(start: w.range.start, end: obj.range.end),
          label: [
            w,
            verb,
            obj,
          ].map((item) => item.range.textInside(text)).join(' · '),
          note: pt
              ? 'Sujeito · verbo · objeto. Confira a variedade das estruturas.'
              : 'Subject · verb · object. Check for variety in sentence structure.',
        );
      }
    }
    previous = candidates;
  }
  // A fragment without a subject often has no dependency tree for the
  // auxiliary. Preserve useful feedback for inputs like "foi escrita".
  if (issue == Issue.passive &&
      grouped.isEmpty &&
      doc.length == 1 &&
      !doc.first.any((w) => w.subject))
    return _issues(proseText(text), pt, issue);
  return grouped.values.toList();
}
