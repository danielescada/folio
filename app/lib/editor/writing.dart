part of '../main.dart';

extension WritingPreferences on _DeskState {
  double get textWidth => switch (db.prefs['textWidth']) {
    'narrow' => 565,
    'wide' => 920,
    _ => 720,
  };
  double get leading => switch (db.prefs['lineSpacing']) {
    'tight' => 1.4,
    'loose' => 2.0,
    _ => 1.72,
  };
  bool get typewriter => db.prefs['typewriter'] == 'yes';

  void configureText() {
    body.smartPunctuation = db.prefs['smartPunctuation'] == 'yes';
    body.portuguese = db.reviewPt;
    body.focusMode = focusMode
        ? switch (db.prefs['focus']) {
            'paragraph' => FocusScopeMode.paragraph,
            'sentence' => FocusScopeMode.sentence,
            _ => FocusScopeMode.full,
          }
        : FocusScopeMode.full;
    body.paragraphSpacing = switch (db.prefs['paragraphSpacing']) {
      'medium' => .45,
      'large' => .85,
      _ => 0,
    };
  }

  Future<void> writing() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) {
          void change(String key, String choice) {
            prefer(key, choice);
            configureText();
            body.refreshStyles();
            refresh();
            update(() {});
          }

          Widget selector(
            String label,
            String key,
            Map<String, String> options,
          ) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: p.soft, fontSize: 13)),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final e in options.entries)
                      ChoiceChip(
                        selected:
                            (db.prefs[key] ?? options.keys.first) == e.key,
                        label: Text(e.value),
                        onSelected: (_) => change(key, e.key),
                      ),
                  ],
                ),
              ],
            ),
          );
          Widget toggle(String key, String title, String description) =>
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: db.prefs[key] == 'yes',
                title: Text(title),
                subtitle: Text(description),
                onChanged: (v) => change(key, v ? 'yes' : 'no'),
              );
          return panel(
            ctx,
            t('Escrita', 'Writing'),
            p,
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                selector(
                  t('Realçar no modo foco', 'Highlight in focus mode'),
                  'focus',
                  {
                    'full': t('Tudo', 'All text'),
                    'paragraph': t('Parágrafo', 'Paragraph'),
                    'sentence': t('Frase', 'Sentence'),
                  },
                ),
                toggle(
                  'typewriter',
                  t('Máquina de escrever', 'Typewriter scrolling'),
                  t(
                    'Centraliza a linha durante a digitação.',
                    'Keep the active line near the center while typing.',
                  ),
                ),
                selector(t('Largura do texto', 'Text width'), 'textWidth', {
                  'normal': t('Normal', 'Normal'),
                  'narrow': t('Estreita', 'Narrow'),
                  'wide': t('Ampla', 'Wide'),
                }),
                selector(t('Entrelinhas', 'Line spacing'), 'lineSpacing', {
                  'normal': t('Normal', 'Normal'),
                  'tight': t('Menor', 'Tight'),
                  'loose': t('Maior', 'Loose'),
                }),
                selector(
                  t('Espaço entre parágrafos', 'Paragraph spacing'),
                  'paragraphSpacing',
                  {
                    'none': t('Nenhum', 'None'),
                    'medium': t('Médio', 'Medium'),
                    'large': t('Grande', 'Large'),
                  },
                ),
                toggle(
                  'smartPunctuation',
                  t('Pontuação inteligente', 'Smart punctuation'),
                  t(
                    'Aspas curvas e travessão. Use -- e espaço no início das falas em português.',
                    'Curly quotes and em dashes. Type two hyphens inside a sentence.',
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> quickOpen() async {
    var filter = '';
    final entries = [
      for (final book in db.books)
        for (final row in db.notes(book['id']))
          (book: db.title(book), name: db.title(row), row: row),
    ];
    final selected = await showDialog<Entry>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) {
          final list = entries
              .where(
                (e) => (e.name + ' ' + e.book).toLowerCase().contains(filter),
              )
              .toList();
          return panel(
            ctx,
            t('Ir para capítulo', 'Go to chapter'),
            p,
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  autofocus: true,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: t('Livro ou capítulo', 'Book or chapter'),
                  ),
                  onChanged: (v) =>
                      update(() => filter = v.trim().toLowerCase()),
                  onSubmitted: (_) {
                    if (list.isNotEmpty) Navigator.pop(ctx, list.first.row);
                  },
                ),
                if (list.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Text(t('Nenhum capítulo', 'No chapters')),
                  )
                else
                  SizedBox(
                    height: math.min(
                      340,
                      math.max(
                        100,
                        (MediaQuery.sizeOf(ctx).height -
                                MediaQuery.viewInsetsOf(ctx).bottom) *
                            .43,
                      ),
                    ),
                    child: ListView.builder(
                      itemCount: list.length,
                      itemBuilder: (ctx, i) => ListTile(
                        title: Text(
                          list[i].name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          list[i].book,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        selected: db.selected == list[i].row['id'],
                        onTap: () => Navigator.pop(ctx, list[i].row),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
    if (mounted && selected != null) open(selected);
  }

  void positionChanged() {
    positionTimer?.cancel();
    positionTimer = Timer(const Duration(milliseconds: 950), savePosition);
  }

  void savePosition() {
    positionTimer?.cancel();
    final row = _attached;
    if (row == null || row['body'] != body.markdown || row['archived'] == true)
      return;
    final scroll = pageScroll.hasClients ? pageScroll.position.pixels : 0.0;
    if (!body.selection.isValid && scroll == 0) return;
    final s = body.selection.isValid
        ? body.sourceSelection
        : const TextSelection.collapsed(offset: -1);
    prefer(
      'position-' + row['id'],
      [row['rev'], s.baseOffset, s.extentOffset, scroll.round()].join('|'),
    );
  }

  double restorePosition(Entry? row) {
    if (row == null) return 0;
    final values = (db.prefs['position-' + row['id']] as String?)?.split('|');
    if (values == null || values.length != 4 || row['rev'] != values.first)
      return 0;
    final a = int.tryParse(values[1]) ?? -1, b = int.tryParse(values[2]) ?? -1;
    if (a >= 0 && b >= 0 && math.max(a, b) <= body.text.length)
      body.selection = TextSelection(baseOffset: a, extentOffset: b);
    final scroll = double.tryParse(values[3]);
    return scroll != null && scroll.isFinite && scroll >= 0 ? scroll : 0;
  }

  void centerCaret() {
    if (!typewriter || !bodyFocus.hasFocus || !body.selection.isCollapsed)
      return;
    final doc = body;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          doc != body ||
          !bodyFocus.hasFocus ||
          !pageScroll.hasClients ||
          !doc.selection.isValid)
        return;
      final pos = pageScroll.position;
      if (pos.isScrollingNotifier.value) return;
      final state = bodyFocus.context
          ?.findAncestorStateOfType<EditableTextState>();
      final viewport = pos.context.notificationContext?.findRenderObject();
      if (state == null || viewport is! RenderBox || !viewport.attached) return;
      final render = state.renderEditable;
      final caret = render.getLocalRectForCaret(doc.selection.extent);
      final y = viewport.globalToLocal(render.localToGlobal(caret.center)).dy;
      final target = (pos.pixels + y - pos.viewportDimension * .48).clamp(
        0.0,
        pos.maxScrollExtent,
      );
      if ((pos.pixels - target).abs() > 2) pageScroll.jumpTo(target);
    });
  }
}
