part of '../main.dart';

typedef _ChapterReview = ({String rev, List<TextRange> ranges, bool fallback});
typedef _Jump = ({Entry row, TextRange range});

int _countWords(String text) => words.allMatches(proseText(text)).length;
Future<List<int>> _counts(List<String> text) async {
  if (text.fold<int>(0, (sum, s) => sum + s.length) < longNoteThreshold)
    return text.map(_countWords).toList();
  return Isolate.run(() => text.map(_countWords).toList());
}

extension BookTools on _DeskState {
  Future<void> wordDetails() async {
    final book = db.book;
    final targetKey = 'target-' + book['id'];
    final chapters = db.notes(book['id']).toList();
    final index = chapters.indexOf(db.current!);
    final counts = await _counts([
      for (final chapter in chapters) chapter['body'] as String,
    ]);
    if (!mounted || index < 0 || !db.hasNote || db.note != chapters[index])
      return;
    final total = counts.fold<int>(0, (sum, value) => sum + value);
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) {
          final goal = int.tryParse(db.prefs[targetKey] ?? '') ?? 0;
          Widget detail(String name, int count) {
            final pages = (count / pageModels[db.model]!).ceil();
            final minutes = (count / 220).ceil();
            final unit = count == 1
                ? t('palavra', 'word')
                : t('palavras', 'words');
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.soft, fontSize: 13),
                  ),
                  Text(
                    '$count $unit',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 21,
                    ),
                  ),
                  Text(
                    t(
                      '≈ $minutes min de leitura · $pages pág.',
                      '≈ $minutes min to read · $pages pp.',
                    ),
                  ),
                ],
              ),
            );
          }

          Future<void> setTarget() async {
            final form = GlobalKey<FormState>();
            var value = goal == 0 ? '' : goal.toString();
            final answer = await showDialog<String>(
              context: ctx,
              builder: (targetCtx) {
                void submit() {
                  if (form.currentState!.validate())
                    Navigator.pop(targetCtx, value);
                }

                return panel(
                  targetCtx,
                  t('Meta do livro', 'Book word target'),
                  p,
                  Form(
                    key: form,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          initialValue: value,
                          autofocus: true,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(9),
                          ],
                          decoration: InputDecoration(
                            labelText: t('Palavras', 'Words'),
                          ),
                          onChanged: (s) => value = s,
                          validator: (s) => (int.tryParse(s ?? '') ?? 0) < 1
                              ? t(
                                  'Informe uma meta maior que zero.',
                                  'Enter a positive target.',
                                )
                              : null,
                          onFieldSubmitted: (_) => submit(),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 12,
                          children: [
                            if (goal > 0)
                              TextButton(
                                onPressed: () => Navigator.pop(targetCtx, ''),
                                child: Text(t('Remover', 'Remove')),
                              ),
                            FilledButton(
                              onPressed: submit,
                              child: Text(t('Salvar', 'Save')),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
            if (!ctx.mounted || answer == null) return;
            prefer(targetKey, answer);
            update(() {});
          }

          return panel(
            ctx,
            t('Contagem de palavras', 'Word count'),
            p,
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                detail(db.title(chapters[index]), counts[index]),
                detail(db.title(book), total),
                if (goal > 0) ...[
                  LinearProgressIndicator(
                    value: (total / goal).clamp(0.0, 1.0),
                  ),
                  const SizedBox(height: 6),
                  Text('$total / $goal  ·  ${(total * 100 / goal).floor()}%'),
                ],
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.flag_outlined),
                  title: Text(t('Meta do livro', 'Book word target')),
                  onTap: setTarget,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.description_outlined),
                  title: Text(t('Estimativa de páginas', 'Page estimate')),
                  subtitle: Text(modelLabel(db.model)),
                  onTap: () async {
                    await models();
                    if (ctx.mounted) update(() {});
                  },
                ),
                Text(
                  t(
                    'Estimativa de leitura a 220 palavras por minuto. A contagem exclui títulos e capítulos arquivados.',
                    'Reading time assumes 220 words per minute. Counts exclude titles and archived chapters.',
                  ),
                  style: TextStyle(color: p.soft, fontSize: 13),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> reviewBook(Entry book) async {
    final label = t('Revisar livro', 'Review book');
    final selection = await menu(
      label,
      [
        (
          '0',
          Icons.spellcheck,
          t('Ortografia e gramática', 'Spelling and grammar'),
        ),
        ('1', Icons.copy_outlined, t('Repetições', 'Repetitions')),
        ('2', Icons.style_outlined, t('Classes', 'Word classes')),
        ('3', Icons.manage_search_outlined, issueTitle),
        ('4', Icons.stacked_bar_chart_outlined, lengthTitle),
      ],
      description: t(
        'Cada capítulo ativo é analisado separadamente.',
        'Checks each active chapter separately.',
      ),
    );
    if (!mounted || selection == null) return;
    final check = int.parse(selection);
    final options = switch (check) {
      2 => categories,
      3 => problems.map((e) => e.$1).toList(),
      4 => lengths.map((e) => e.$1).toList(),
      _ => <String>[],
    };
    int part = 0;
    if (options.isNotEmpty) {
      final pick = await menu(label, [
        for (final (i, name) in options.indexed) ('$i', Icons.search, name),
      ]);
      if (pick == null || !mounted) return;
      part = int.parse(pick);
    }
    // Freeze revisions before caching. No prose or suggestions are saved.
    if (!await save() || !mounted) return;
    final chapters = db.notes(book['id']).toList();
    final pt = db.portuguese(book);
    final key = [
      book['id'],
      pt,
      check,
      part,
      db.prefs['repeatScope'],
      db.prefs['svoStartOnly'],
      db.prefs['hideCommon'],
      db.prefs['groupForms'],
    ].join(':');
    if (bookReviewKey != key) {
      bookReviewKey = key;
      bookReviews.clear();
    }
    final visible = chapters.map((c) => c['id']).toSet();
    bookReviews.removeWhere((id, _) => !visible.contains(id));

    int done = 0;
    bool started = false, cancelled = false, failed = false, basic = false;
    final matched = <Entry>[];
    final jump = await showDialog<_Jump>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) {
          bool live() =>
              !cancelled &&
              mounted &&
              ctx.mounted &&
              ModalRoute.of(ctx)?.isActive == true;
          Future<void> run() async {
            try {
              for (final c in chapters) {
                if (!live()) return;
                final id = c['id'] as String, rev = c['rev'] as String;
                final old = bookReviews[id];
                if (old == null || old.rev != rev || old.fallback) {
                  var fallback = false;
                  final findings = await analyzeText(
                    c['body'],
                    check,
                    part,
                    db,
                    portuguese: pt,
                    isCurrent: live,
                    onParserError: () => fallback = true,
                  );
                  if (!live()) return;
                  final ranges =
                      findings.expand((f) => f.ranges).toSet().toList()
                        ..sort((a, b) => a.start.compareTo(b.start));
                  bookReviews[id] = (
                    rev: rev,
                    ranges: ranges,
                    fallback: fallback,
                  );
                }
                final result = bookReviews[id]!;
                if (result.ranges.isNotEmpty) matched.add(c);
                basic |= result.fallback;
                done++;
                if (done % 5 == 0 || done == chapters.length) {
                  update(() {});
                  if (done != chapters.length)
                    await Future<void>.delayed(Duration.zero);
                }
              }
            } catch (_) {
              if (live()) update(() => failed = true);
            }
          }

          if (!started) {
            started = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (live()) unawaited(run());
            });
          }
          final working = done < chapters.length && !failed;
          Future<void> jumpTo(Entry row, List<TextRange> hits) async {
            final text = row['body'] as String;
            final hit = hits.length == 1
                ? hits.single
                : await showDialog<TextRange>(
                    context: ctx,
                    builder: (inner) => panel(
                      inner,
                      db.title(row),
                      p,
                      SizedBox(
                        height: math.min(
                          350,
                          MediaQuery.sizeOf(inner).height * .5,
                        ),
                        child: ListView.builder(
                          itemCount: hits.length,
                          itemBuilder: (_, i) {
                            final pos = hits[i];
                            final end = math.min(pos.end, pos.start + 80);
                            return ListTile(
                              title: Text(
                                text.substring(pos.start, end),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                text.substring(
                                  math.max(0, pos.start - 32),
                                  math.min(text.length, end + 42),
                                ),
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                              onTap: () => Navigator.pop(inner, pos),
                            );
                          },
                        ),
                      ),
                    ),
                  );
            if (hit != null && ctx.mounted && live())
              Navigator.pop(ctx, (row: row, range: hit));
          }

          return panel(
            ctx,
            options.isEmpty ? label : options[part],
            p,
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${db.title(book)} · $done / ${chapters.length}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (working) ...[
                  LinearProgressIndicator(value: done / chapters.length),
                  TextButton(
                    onPressed: () {
                      cancelled = true;
                      Navigator.pop(ctx);
                    },
                    child: Text(t('Cancelar', 'Cancel')),
                  ),
                ],
                if (basic)
                  Text(
                    t(
                      'Alguns capítulos usaram a revisão básica.',
                      'Some chapters used basic review.',
                    ),
                  ),
                if (failed)
                  Text(
                    t(
                      'A revisão foi interrompida. Tente de novo.',
                      'Review stopped. Please try again.',
                    ),
                  ),
                if (!working && !failed && matched.isEmpty)
                  Text(t('Nenhum resultado', 'No matches')),
                if (matched.isNotEmpty)
                  SizedBox(
                    height: math.min(320, MediaQuery.sizeOf(ctx).height * .42),
                    child: ListView.builder(
                      itemCount: matched.length,
                      itemBuilder: (_, i) {
                        final row = matched[i],
                            hits = bookReviews[row['id']]!.ranges;
                        return ListTile(
                          title: Text(
                            db.title(row),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Text(hits.length.toString()),
                          onTap: () => jumpTo(row, hits),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
    cancelled = true;
    if (!mounted || jump == null) return;
    goToPassage(jump.row['id'], jump.range);
  }
}
