part of '../main.dart';

const _editorFonts = {
  'SourceSerif': 'Source Serif 4',
  'AtkinsonHyperlegibleNext': 'Atkinson Hyperlegible Next',
  'EBGaramond': 'EB Garamond',
  'IBMPlexMono': 'IBM Plex Mono',
  'Literata': 'Literata',
  'SourceSans3': 'Source Sans 3',
};

extension DeskControls on _DeskState {
  String get editorFont {
    final saved = db.prefs['editorFont'];
    return _editorFonts.containsKey(saved) ? saved : 'SourceSerif';
  }

  Widget control(
    IconData icon,
    String hint,
    VoidCallback action, {
    bool active = false,
    String? glyph,
    bool label = false,
    double? size,
  }) {
    final color = active ? p.accent : p.soft;
    return Semantics(
      button: true,
      selected: active ? true : null,
      child: Tooltip(
        message: hint,
        child: Material(
          color: active ? p.active : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            onTap: action,
            borderRadius: BorderRadius.circular(6),
            child: Container(
              padding: label
                  ? const EdgeInsets.symmetric(horizontal: 10)
                  : EdgeInsets.zero,
              height: size ?? buttonSize,
              width: label ? null : size ?? buttonSize,
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (glyph != null)
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          glyph,
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            fontSize: 15,
                            color: p.ink,
                          ),
                        ),
                      ),
                    )
                  else
                    Icon(icon, size: 18, color: color),
                  if (label) ...[
                    const SizedBox(width: 8),
                    Text(hint, style: TextStyle(color: color, fontSize: 13)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget sideRow(
    IconData icon,
    String text,
    VoidCallback action, {
    bool selected = false,
    bool strong = false,
  }) {
    final color = selected
        ? p.accent
        : strong
        ? p.ink
        : p.soft;
    return Semantics(
      selected: selected ? true : null,
      button: true,
      child: Material(
        color: selected ? p.active : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: action,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            constraints: BoxConstraints(minHeight: buttonSize),
            padding: EdgeInsets.symmetric(
              horizontal: 10,
              vertical: touch ? 13 : 10,
            ),
            child: Row(
              children: [
                Icon(icon, size: 17, color: color),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: color,
                      fontSize: strong ? 14 : 13,
                      fontWeight: strong || selected
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget library() {
    final newLabel = t('Nova nota', 'New note');
    final notes = <String, List<Entry>>{};
    for (final row in db.items) {
      final parent = row['book'];
      if (parent != 'root' &&
          row['archived'] != true &&
          !folded.contains(parent)) {
        (notes[parent] ??= []).add(row);
      }
    }
    final header = SizedBox(
      height: 64,
      child: Row(
        children: [
          const SizedBox(width: 8),
          CustomPaint(size: const Size.square(29), painter: _Nib(p.accent)),
          const SizedBox(width: 7),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Fólio',
                  style: TextStyle(
                    fontFamily: 'SourceSerif',
                    color: p.ink,
                    fontWeight: FontWeight.bold,
                    fontSize: 29,
                    letterSpacing: -1,
                  ),
                ),
              ),
            ),
          ),
          control(
            Icons.search,
            t('Ir para capítulo', 'Go to chapter'),
            quickOpen,
          ),
          control(
            Icons.view_sidebar_outlined,
            t('Ocultar biblioteca', 'Hide library'),
            toggleLibrary,
          ),
        ],
      ),
    );
    Widget nested(Widget child) => Container(
      margin: const EdgeInsets.only(left: 11),
      padding: const EdgeInsets.only(left: 10),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: p.border)),
      ),
      child: child,
    );
    // Keep each note as a separate lazy child. A Column for a whole book
    // would rebuild every chapter whenever the current manuscript changes.
    final books = <WidgetBuilder>[
      (_) => Row(
        children: [
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              t('MEUS LIVROS', 'MY BOOKS'),
              style: TextStyle(
                fontSize: 11,
                color: p.soft,
                letterSpacing: 1.6,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          control(Icons.add, t('Novo livro', 'New book'), newBook),
        ],
      ),
      for (final book in db.books) ...[
        (_) => const SizedBox(height: 8),
        (_) => Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                expanded: !folded.contains(book['id']),
                child: InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () {
                    if (!folded.remove(book['id'])) folded.add(book['id']);
                    refresh();
                  },
                  child: Container(
                    constraints: BoxConstraints(minHeight: buttonSize),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Icon(
                          folded.contains(book['id'])
                              ? Icons.chevron_right
                              : Icons.expand_more,
                          size: 17,
                          color: p.soft,
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          folded.contains(book['id'])
                              ? Icons.book_outlined
                              : Icons.menu_book_outlined,
                          size: 17,
                          color: p.ink,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            db.title(book),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: p.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            control(
              Icons.more_horiz,
              t('Opções do livro', 'Book options'),
              () => bookMenu(book),
            ),
          ],
        ),
        if (!folded.contains(book['id'])) ...[
          (_) => const SizedBox(height: 5),
          for (final row in db.ordered(
            book,
            notes[book['id']] ?? const <Entry>[],
          ))
            (_) => nested(
              sideRow(
                Icons.description_outlined,
                db.title(row),
                () => open(row),
                selected: db.selected == row['id'],
              ),
            ),
          (_) => nested(sideRow(Icons.add, newLabel, () => newNote(book))),
          (_) => const SizedBox(height: 5),
        ],
      ],
    ];
    final actions = <Widget>[
      Divider(color: p.border, height: 1),
      const SizedBox(height: 8),
      sideRow(Icons.sync, t('Sincronizar', 'Sync'), syncMenu),
      sideRow(Icons.archive_outlined, t('Arquivo', 'Archive'), archiveMenu),
      sideRow(
        Icons.settings_outlined,
        t('Configurações', 'Settings'),
        settings,
      ),
      const SizedBox(height: 10),
    ];
    return Container(
      decoration: BoxDecoration(
        color: p.side,
        border: Border(right: BorderSide(color: p.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: LayoutBuilder(
        builder: (context, space) {
          // With a landscape keyboard the pinned controls alone can be
          // taller than the available area. Keep every action reachable.
          final scaled = MediaQuery.textScalerOf(context).scale(13);
          if (space.maxHeight < 250 + 5 * scaled) {
            final rows = <WidgetBuilder>[
              (_) => header,
              ...books,
              (_) => const SizedBox(height: 12),
              for (final action in actions) (_) => action,
            ];
            return ListView.builder(
              key: const PageStorageKey('compactLibrary'),
              padding: EdgeInsets.zero,
              itemCount: rows.length,
              itemBuilder: (ctx, index) => rows[index](ctx),
            );
          }
          return Column(
            children: [
              header,
              Expanded(
                child: ListView.builder(
                  key: const PageStorageKey('library'),
                  padding: const EdgeInsets.only(top: 20, bottom: 16),
                  itemCount: books.length,
                  itemBuilder: (ctx, index) => books[index](ctx),
                ),
              ),
              ...actions,
            ],
          );
        },
      ),
    );
  }

  Widget emptyPage(bool wide) {
    final empty = db.books.isEmpty;
    return Column(
      children: [
        if (!wide || failed)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                if (!wide)
                  control(
                    Icons.view_sidebar_outlined,
                    t('Biblioteca', 'Library'),
                    toggleLibrary,
                  ),
                const Spacer(),
                if (failed)
                  control(
                    Icons.error_outline,
                    t('Tentar salvar', 'Retry saving'),
                    save,
                  ),
              ],
            ),
          ),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    empty
                        ? Icons.menu_book_outlined
                        : Icons.description_outlined,
                    size: 34,
                    color: p.soft,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    empty
                        ? t('Biblioteca vazia', 'Empty library')
                        : db.title(db.book),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'SourceSerif',
                      color: p.ink,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    icon: const Icon(Icons.add, size: 18),
                    onPressed: empty ? newBook : () => newNote(db.book),
                    label: Text(
                      empty
                          ? t('Novo livro', 'New book')
                          : t('Nova nota', 'New note'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget header(double width, bool wide, bool short) {
    return Container(
      height: short
          ? 43
          : width < 560
          ? 52
          : 66,
      padding: EdgeInsets.symmetric(horizontal: width < 540 ? 5 : 20),
      child: Row(
        children: [
          if (!wide && !focusMode)
            control(
              Icons.view_sidebar_outlined,
              t('Biblioteca', 'Library'),
              toggleLibrary,
            ),
          if (!focusMode) ...[
            const SizedBox(width: 7),
            if (width > 460) ...[
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: width * .3),
                child: Text(
                  db.title(db.book),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: TextStyle(fontSize: 13, color: p.soft),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9),
                child: Icon(Icons.chevron_right, size: 14, color: p.soft),
              ),
            ],
            Expanded(
              flex: 2,
              child: Text(
                db.title(db.note),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: TextStyle(fontSize: 13, color: p.ink),
              ),
            ),
          ] else
            const Spacer(),
          if (failed)
            control(
              Icons.error_outline,
              t('Tentar salvar', 'Retry saving'),
              save,
            )
          else if (width >= 610 && !focusMode) ...[
            Icon(
              saving || db.dirty ? Icons.schedule : Icons.done_all,
              size: 16,
              color: p.accent,
            ),
            const SizedBox(width: 6),
            Text(
              saving || db.dirty
                  ? t('Salvando…', 'Saving…')
                  : t('Salvo', 'Saved'),
              style: TextStyle(fontSize: 12, color: p.soft),
            ),
            const SizedBox(width: 16),
          ],
          control(
            focusMode ? Icons.fullscreen_exit : Icons.fullscreen,
            t('Modo foco', 'Focus mode'),
            toggleFocus,
          ),
          if (!focusMode)
            control(
              Icons.more_horiz,
              t('Opções da nota', 'Note options'),
              noteMenu,
            ),
        ],
      ),
    );
  }

  Widget toolbar(double width) {
    Widget emphasis(IconData icon, String label, String marker) =>
        ListenableBuilder(
          listenable: body,
          builder: (_, _) => control(
            icon,
            label,
            () => format(marker),
            active: body.active(marker),
          ),
        );
    Widget rule() => Container(
      width: 1,
      height: 18,
      color: p.border,
      margin: const EdgeInsets.symmetric(horizontal: 5),
    );
    return TextFieldTapRegion(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: p.paper,
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            if (!p.dark)
              const BoxShadow(
                color: Color(0x09000000),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
          ],
        ),
        padding: EdgeInsets.symmetric(horizontal: 6, vertical: touch ? 0 : 3),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              control(
                Icons.title,
                t('Título', 'Heading'),
                () => format('# ', line: true),
                glyph: 'H₁',
              ),
              control(
                Icons.title,
                t('Subtítulo', 'Subheading'),
                () => format('## ', line: true),
                glyph: 'H₂',
              ),
              rule(),
              emphasis(Icons.format_bold, t('Negrito', 'Bold'), '**'),
              emphasis(Icons.format_italic, t('Itálico', 'Italic'), '*'),
              emphasis(
                Icons.strikethrough_s,
                t('Tachado', 'Strikethrough'),
                '~~',
              ),
              rule(),
              control(
                Icons.format_quote,
                t('Citação', 'Quote'),
                () => format('> ', line: true),
              ),
              control(
                Icons.format_list_bulleted,
                t('Lista', 'List'),
                () => format('- ', line: true),
              ),
              control(
                Icons.format_list_numbered,
                t('Lista numerada', 'Numbered list'),
                () => format('1. ', line: true),
              ),
              control(Icons.link, 'Link', insertLink),
              rule(),
              control(Icons.undo, t('Desfazer', 'Undo'), () => undoEdit()),
              control(Icons.redo, t('Refazer', 'Redo'), () => undoEdit(true)),
            ],
          ),
        ),
      ),
    );
  }

  Widget page(double width, bool short) {
    final margin = math.max(width < 550 ? 21.0 : 40.0, (width - textWidth) / 2);
    final font = editorFont;
    return LayoutBuilder(
      builder: (context, size) {
        return SingleChildScrollView(
          key: PageStorageKey('manuscript-$attachedId'),
          controller: pageScroll,
          padding: EdgeInsets.fromLTRB(
            margin,
            short
                ? 12
                : width < 550
                ? 30
                : 54,
            margin,
            typewriter ? math.max(90, size.maxHeight * .5) : 90,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: buttonSize),
                child: Semantics(
                  label: t('Título da nota', 'Note title'),
                  child: TextField(
                    key: const ValueKey('title'),
                    controller: title,
                    focusNode: titleFocus,
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: font,
                      fontSize: short
                          ? 27
                          : width < 550
                          ? 31
                          : 40,
                      height: 1.25,
                      color: p.ink,
                      fontWeight: FontWeight.bold,
                      letterSpacing: font == 'SourceSerif' ? -.9 : 0,
                    ),
                    decoration: InputDecoration.collapsed(
                      hintText: t('Sem título', 'Untitled'),
                      hintStyle: TextStyle(color: p.soft),
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    onSubmitted: (_) => bodyFocus.requestFocus(),
                  ),
                ),
              ),
              SizedBox(height: short ? 6 : 18),
              ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: math.max(52.0, size.maxHeight - 207),
                ),
                child: GestureDetector(
                  // This only extends the text field's tap area into blank space.
                  excludeFromSemantics: true,
                  behavior: HitTestBehavior.translucent,
                  onTap: () => bodyFocus.requestFocus(),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Actions(
                      actions: {
                        UndoTextIntent: CallbackAction<UndoTextIntent>(
                          onInvoke: (_) => undoEdit(),
                        ),
                        RedoTextIntent: CallbackAction<RedoTextIntent>(
                          onInvoke: (_) => undoEdit(true),
                        ),
                      },
                      child: Semantics(
                        label: t('Texto da nota', 'Note text'),
                        child: TextField(
                          key: const ValueKey('body'),
                          controller: body,
                          focusNode: bodyFocus,
                          textCapitalization: TextCapitalization.sentences,
                          keyboardType: TextInputType.multiline,
                          smartQuotesType: SmartQuotesType.disabled,
                          smartDashesType: SmartDashesType.disabled,
                          minLines: 3,
                          maxLines: null,
                          style: TextStyle(
                            fontFamily: font,
                            fontSize: width < 550 ? 18 : 20,
                            height: leading,
                            letterSpacing: 0,
                            fontWeight: FontWeight.normal,
                            color: p.ink,
                          ),
                          decoration: InputDecoration.collapsed(
                            hintText: t('Comece a escrever…', 'Start writing…'),
                            hintStyle: TextStyle(color: p.soft),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Nib extends CustomPainter {
  final Color color;
  _Nib(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 56);
    final path = Path()
      ..moveTo(4, 52)
      ..lineTo(36, 17)
      ..moveTo(11, 44)
      ..lineTo(11, 27)
      ..lineTo(29, 7)
      ..cubicTo(43, -7, 60, 13, 46, 27)
      ..lineTo(30, 44)
      ..close()
      ..moveTo(22, 33)
      ..lineTo(39, 33);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = color
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 3.3,
    );
  }

  @override
  bool shouldRepaint(_Nib old) => old.color != color;
}
