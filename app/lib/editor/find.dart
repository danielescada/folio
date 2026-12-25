part of '../main.dart';

typedef _Edit = ({String before, String after});
typedef _Chapter = ({String id, String name, String text});
typedef _Result = ({String id, String name, Matches matches});

Future<List<_Result>> _searchChapters(
  List<_Chapter> chapters,
  String query,
  bool exact,
  bool whole, {
  String? replacement,
  int? only,
  int offset = 0,
}) async {
  List<_Result> run() {
    final results = <_Result>[];
    for (final c in chapters) {
      final matches = searchProse(
        c.text,
        query,
        whole: whole,
        exact: exact,
        replacement: replacement,
        only: only,
        offset: offset,
      );
      if (matches.count > 0)
        results.add((id: c.id, name: c.name, matches: matches));
    }
    return results;
  }

  if (chapters.fold<int>(0, (n, e) => n + e.text.length) < longNoteThreshold)
    return run();
  return Isolate.run(run);
}

extension ManuscriptActions on _DeskState {
  Future<void> chapterOrder(Entry book) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) {
          final chapters = db.notes(book['id']).toList();
          void move(int old, int next) {
            db.moveChapter(book, old, next);
            schedule();
            update(() {});
          }

          return panel(
            ctx,
            t('Organizar capítulos', 'Organize chapters'),
            p,
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: math.min(390, MediaQuery.sizeOf(ctx).height * .52),
              ),
              child: ReorderableListView.builder(
                shrinkWrap: true,
                buildDefaultDragHandles: false,
                itemCount: chapters.length,
                onReorderItem: move,
                itemBuilder: (ctx, i) => Row(
                  key: ValueKey(chapters[i]['id']),
                  children: [
                    ReorderableDragStartListener(
                      index: i,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 5,
                        ),
                        child: Icon(Icons.drag_handle),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        db.title(chapters[i]),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 2,
                      ),
                    ),
                    IconButton(
                      tooltip: t('Mover para cima', 'Move up'),
                      onPressed: i > 0 ? () => move(i, i - 1) : null,
                      icon: const Icon(Icons.arrow_upward, size: 18),
                    ),
                    IconButton(
                      tooltip: t('Mover para baixo', 'Move down'),
                      onPressed: i + 1 < chapters.length
                          ? () => move(i, i + 1)
                          : null,
                      icon: const Icon(Icons.arrow_downward, size: 18),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> reviewLanguage(Entry book) async {
    final lang = await menu(t('Idioma da revisão', 'Review language'), [
      ('auto', Icons.language, t('Usar idioma do app', 'Use app language')),
      ('pt', Icons.language, 'Português'),
      ('en', Icons.language, 'English'),
    ], selected: db.language(book));
    if (!mounted || lang == null) return;
    db.setLanguage(book, lang);
    schedule();
    if (db.hasNote && book == db.book) {
      measure();
      if (tool >= 0) review();
    }
  }

  void goToPassage(String id, TextRange source) {
    final chapter = db.items
        .where((r) => r['id'] == id && r['archived'] != true)
        .firstOrNull;
    if (chapter == null || source.end > (chapter['body'] as String).length)
      return;
    open(chapter);
    final doc = body;
    final range = body.visibleRange(source);
    body.selection = TextSelection(
      baseOffset: range.start,
      extentOffset: range.end,
    );
    if (!touch) bodyFocus.requestFocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || body != doc) return;
      final editable = bodyFocus.context
          ?.findAncestorStateOfType<EditableTextState>();
      editable?.bringIntoView(TextPosition(offset: range.start));
    });
  }

  void undoEdit([bool redo = false]) {
    final edits = redo ? bulkRedo : bulkUndo;
    if (edits == null) {
      if (redo) {
        body.redo();
      } else {
        body.undo();
      }
      return;
    }
    applyGroup(edits, undo: !redo);
  }

  void applyGroup(Map<String, _Edit> edits, {bool undo = false}) {
    try {
      db.replaceBodies(edits);
      final inverse = {
        for (final entry in edits.entries)
          entry.key: (before: entry.value.after, after: entry.value.before),
      };
      open(db.current);
      bulkUndo = undo ? null : inverse;
      bulkRedo = undo ? inverse : null;
      final messenger = ScaffoldMessenger.of(context);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              undo
                  ? t('Alterações desfeitas', 'Changes undone')
                  : t('Texto substituído', 'Text replaced'),
            ),
            action: SnackBarAction(
              label: undo ? t('Refazer', 'Redo') : t('Desfazer', 'Undo'),
              onPressed: () {
                if (mounted) applyGroup(inverse, undo: !undo);
              },
            ),
          ),
        );
    } catch (error) {
      bulkUndo = bulkRedo = null;
      message(
        error is FormatException
            ? storageError(error)
            : t(
                'O texto mudou. Refaça a busca.',
                'Text changed. Search again.',
              ),
      );
    }
  }

  Future<void> findText() async {
    if (!db.hasNote) return;
    final book = db.book;
    final current = db.selected;
    final selected = body.selection;
    var query = selected.isValid && selected.end - selected.start < 120
        ? selected.textInside(body.text)
        : '';
    if (query.contains('\n')) query = '';
    var replacement = '';
    bool all = false,
        exact = false,
        whole = false,
        replacing = false,
        pending = false,
        working = false;
    var serial = 0;
    Timer? debounce;
    List<_Result> results = [];
    List<_Chapter> targets() => [
      for (final row in all ? db.notes(book['id']) : [db.note])
        (
          id: row['id'] as String,
          name: db.title(row),
          text: row['body'] as String,
        ),
    ];
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) {
          Future<void> more(_Result result) async {
            final ticket = serial;
            final docs = targets().where((c) => c.id == result.id).toList();
            final extra = await _searchChapters(
              docs,
              query,
              exact,
              whole,
              offset: result.matches.hits.length,
            );
            if (!ctx.mounted || ticket != serial || extra.isEmpty) return;
            final hits = extra.single.matches.hits;
            if (hits.isNotEmpty &&
                hits.first.index == result.matches.hits.length) {
              update(() => result.matches.hits.addAll(hits));
            }
          }

          void search() {
            debounce?.cancel();
            final ticket = ++serial;
            update(() {
              pending = query.isNotEmpty;
              results = [];
            });
            if (query.isEmpty) return;
            debounce = Timer(const Duration(milliseconds: 160), () async {
              if (!ctx.mounted || ticket != serial) return;
              final found = await _searchChapters(
                targets(),
                query,
                exact,
                whole,
              );
              if (ctx.mounted && ticket == serial)
                update(() {
                  results = found;
                  pending = false;
                });
            });
          }

          if (serial == 0 && query.isNotEmpty) {
            serial++;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (ctx.mounted) search();
            });
          }
          final count = results.fold<int>(0, (n, r) => n + r.matches.count);
          final editable = results.fold<int>(
            0,
            (n, r) => n + r.matches.editable,
          );
          Future<void> replace([String? id, int? index]) async {
            if (working || current != db.selected) return;
            final docs = targets()
                .where((c) => id == null || id == c.id)
                .toList();
            final needle = query, insert = replacement;
            update(() => working = true);
            if ((index == null ? editable : 1) * insert.length > limit) {
              update(() => working = false);
              await menu(
                t('Tamanho excedido', 'Size limit'),
                [],
                description: storageError(const FormatException('16 MiB')),
              );
              return;
            }
            final ticket = serial;
            final computed = await _searchChapters(
              docs,
              needle,
              exact,
              whole,
              replacement: insert,
              only: index,
            );
            if (!ctx.mounted) return;
            update(() => working = false);
            if (ticket != serial || insert != replacement) return;
            final before = {for (final c in docs) c.id: c.text};
            final edits = <String, _Edit>{
              for (final r in computed)
                if (r.matches.updated != null &&
                    r.matches.updated != before[r.id])
                  r.id: (before: before[r.id]!, after: r.matches.updated!),
            };
            if (edits.isEmpty) return;
            if (index == null) {
              final ok = await menu(
                t('Conferir alterações', 'Review changes'),
                [('apply', Icons.done, t('Substituir tudo', 'Replace all'))],
                description: [
                  '“$needle” → “$insert”',
                  t(
                    '$editable ocorrências em ${edits.length} capítulos',
                    '$editable matches in ${edits.length} chapters',
                  ),
                  for (final hit in computed.take(5))
                    hit.name + ' · ' + hit.matches.hits.first.excerpt,
                ].join('\n'),
              );
              if (ok == null || !ctx.mounted) return;
            }
            Navigator.pop(ctx);
            applyGroup(edits);
          }

          Widget flag(String label, bool on, VoidCallback change) => FilterChip(
            label: Text(label),
            selected: on,
            onSelected: (_) {
              change();
              search();
            },
          );
          return panel(
            ctx,
            t('Localizar', 'Find'),
            p,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  autofocus: true,
                  initialValue: query,
                  decoration: InputDecoration(
                    labelText: t('Buscar no texto', 'Search text'),
                    suffixIcon: IconButton(
                      icon: Icon(
                        replacing ? Icons.expand_less : Icons.find_replace,
                      ),
                      tooltip: t('Substituir', 'Replace'),
                      onPressed: () => update(() => replacing = !replacing),
                    ),
                  ),
                  onChanged: (v) {
                    query = v;
                    search();
                  },
                ),
                if (replacing)
                  TextFormField(
                    initialValue: replacement,
                    decoration: InputDecoration(
                      labelText: t('Substituir por', 'Replace with'),
                    ),
                    onChanged: (v) => replacement = v,
                  ),
                Wrap(
                  spacing: 5,
                  children: [
                    flag(t('Livro', 'Book'), all, () => all = !all),
                    flag('Aa', exact, () => exact = !exact),
                    flag(
                      t('Palavra inteira', 'Whole word'),
                      whole,
                      () => whole = !whole,
                    ),
                  ],
                ),
                if (pending || working)
                  const LinearProgressIndicator()
                else if (query.isNotEmpty)
                  Text(
                    count == 1
                        ? t('1 resultado', '1 result')
                        : t('$count resultados', '$count results'),
                  ),
                if (count > editable)
                  Text(
                    t(
                      'Trechos que atravessam um link são protegidos.',
                      'Matches across a link boundary are protected.',
                    ),
                  ),
                if (replacing && editable > 0)
                  TextButton(
                    onPressed: working ? null : () => replace(),
                    child: Text(t('Substituir tudo', 'Replace all')),
                  ),
                if (results.isNotEmpty)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: math.min(
                        260,
                        MediaQuery.sizeOf(ctx).height * .33,
                      ),
                    ),
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final result in results) ...[
                          if (all)
                            Text(
                              result.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          for (final hit in result.matches.hits)
                            ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: hit.emphasis.textBefore(
                                        hit.excerpt,
                                      ),
                                    ),
                                    TextSpan(
                                      text: hit.emphasis.textInside(
                                        hit.excerpt,
                                      ),
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        backgroundColor: p.active,
                                        color: p.ink,
                                      ),
                                    ),
                                    TextSpan(
                                      text: hit.emphasis.textAfter(hit.excerpt),
                                    ),
                                  ],
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              onTap: () {
                                Navigator.pop(ctx);
                                goToPassage(result.id, hit.range);
                              },
                              trailing: replacing && hit.editable
                                  ? IconButton(
                                      tooltip: t(
                                        'Substituir ocorrência',
                                        'Replace match',
                                      ),
                                      onPressed: working
                                          ? null
                                          : () => replace(result.id, hit.index),
                                      icon: const Icon(Icons.find_replace),
                                    )
                                  : null,
                            ),
                          if (result.matches.count > result.matches.hits.length)
                            TextButton(
                              onPressed: () => more(result),
                              child: Text(
                                t('Ver mais resultados', 'Show more matches'),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
    debounce?.cancel();
  }
}
