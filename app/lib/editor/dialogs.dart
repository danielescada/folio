part of '../main.dart';

typedef Option = (String, IconData, String);

extension DeskDialogs on _DeskState {
  // Keep the same form subtree as the software keyboard opens and closes.
  // Replacing a scroll view here would also replace the active text field.
  bool _shortDialog(BuildContext ctx) {
    final media = MediaQuery.of(ctx);
    return media.size.height -
            media.viewInsets.vertical -
            media.padding.vertical <
        280;
  }

  Future<String?> menu(
    String heading,
    List<Option> choices, {
    String? description,
    String? selected,
  }) async {
    if (!mounted) return null;
    return showDialog<String>(
      context: context,
      builder: (ctx) => panel(
        ctx,
        heading,
        p,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (description != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Text(
                  description,
                  style: TextStyle(fontSize: 14, height: 1.5, color: p.soft),
                ),
              ),
            for (final (id, icon, label) in choices)
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
                selected: id == selected,
                selectedTileColor: p.active,
                leading: icon == Icons.cloud_outlined
                    ? CloudIcon(id)
                    : Icon(id == selected ? Icons.check : icon, size: 20),
                title: Text(label, style: const TextStyle(fontSize: 15)),
                onTap: () => Navigator.pop(ctx, id),
              ),
          ],
        ),
      ),
    );
  }

  Future<String?> ask(String heading, [String initial = '']) async {
    final form = GlobalKey<FormState>();
    var result = initial;
    return showDialog<String>(
      context: context,
      builder: (ctx) {
        void submit() {
          if (form.currentState!.validate()) Navigator.pop(ctx, result.trim());
        }

        final short = _shortDialog(ctx);
        return AlertDialog(
          scrollable: true,
          insetPadding: short ? const EdgeInsets.all(4) : null,
          actionsPadding: short
              ? const EdgeInsets.symmetric(horizontal: 8)
              : null,
          backgroundColor: p.paper,
          title: Text(heading),
          content: Form(
            key: form,
            child: TextFormField(
              autofocus: true,
              initialValue: initial,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: (value) => (value ?? '').trim().isEmpty
                  ? t('Campo obrigatório', 'Required')
                  : null,
              onChanged: (s) => result = s,
              onFieldSubmitted: (_) => submit(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(t('Cancelar', 'Cancel')),
            ),
            FilledButton(
              onPressed: submit,
              child: Text(t('Confirmar', 'Confirm')),
            ),
          ],
        );
      },
    );
  }

  Future<void> insertLink() async {
    if (body.showMarkdown) {
      format('[', right: '](https://)');
      return;
    }
    final doc = body;
    final selected = doc.selection.isValid && !doc.selection.isCollapsed;
    if (selected && doc.active('[')) {
      format('[');
      return;
    }
    final label = selected ? null : await ask(t('Texto do link', 'Link text'));
    if (!mounted || doc != body || (!selected && label == null)) return;
    final address = await ask(t('Endereço do link', 'Link address'));
    if (!mounted || doc != body || address == null) return;
    doc.addLink(label, address);
    bodyFocus.requestFocus();
  }

  Future<void> newBook() async {
    final name = await ask(t('Novo livro', 'New book'));
    if (name == null || !mounted) return;
    newNote(db.add(name, 'root', ''));
  }

  void archive(Entry row) {
    db.change(row, 'archived', true);
    db.ensureSelection();
    open(db.current);
  }

  Future<void> bookMenu(Entry book) async {
    final option = await menu(db.title(book), [
      ('rename', Icons.edit_outlined, t('Renomear livro', 'Rename book')),
      ('add', Icons.add, t('Nova nota', 'New note')),
      if (db.notes(book['id']).length > 1)
        ('order', Icons.reorder, t('Organizar capítulos', 'Organize chapters')),
      if (db.notes(book['id']).isNotEmpty)
        (
          'review',
          Icons.manage_search_outlined,
          t('Revisar livro', 'Review book'),
        ),
      ('language', Icons.translate, t('Idioma da revisão', 'Review language')),
      (
        'import',
        Icons.file_upload_outlined,
        t('Importar Markdown', 'Import Markdown'),
      ),
      ('export', Icons.file_download_outlined, t('Exportar…', 'Export…')),
      ('archive', Icons.archive_outlined, t('Arquivar livro', 'Archive book')),
    ]);
    if (!mounted) return;
    switch (option) {
      case 'review':
        await reviewBook(book);
      case 'order':
        await chapterOrder(book);
      case 'language':
        await reviewLanguage(book);
      case 'rename':
        final name = await ask(t('Nome do livro', 'Book name'), book['title']);
        if (name == null || !mounted) return;
        db.change(book, 'title', name);
        schedule();
      case 'add':
        newNote(book);
      case 'import':
        await importFile(book);
      case 'export':
        await export(book);
      case 'archive':
        archive(book);
    }
  }

  Future<void> noteMenu() async {
    final chapters = db.notes(db.book['id']).toList();
    final index = chapters.indexOf(db.note);
    final option = await menu(t('Nota', 'Note'), [
      ('find', Icons.search, t('Localizar e substituir', 'Find and replace')),
      if (index > 0)
        ('up', Icons.arrow_upward, t('Mover para cima', 'Move up')),
      if (index + 1 < chapters.length)
        ('down', Icons.arrow_downward, t('Mover para baixo', 'Move down')),
      (
        'open',
        Icons.file_upload_outlined,
        t('Importar Markdown', 'Import Markdown'),
      ),
      ('export', Icons.file_download_outlined, t('Exportar…', 'Export…')),
      ('archive', Icons.archive_outlined, t('Arquivar nota', 'Archive note')),
    ]);
    if (!mounted) return;
    switch (option) {
      case 'find':
        await findText();
      case 'up':
      case 'down':
        db.moveChapter(db.book, index, index + (option == 'up' ? -1 : 1));
        schedule();
      case 'open':
        await importFile();
      case 'export':
        await export(db.note);
      case 'archive':
        archive(db.note);
    }
  }

  Future<void> importFile([Entry? target]) async {
    final bookId = (target ?? db.book)['id'] as String;
    try {
      final file = await db.backend('open', {});
      if (!mounted || file == null) return;
      open(
        db.importMarkdown(
          file['name'] ?? 'Fólio',
          file['text'],
          bookId: bookId,
        ),
      );
    } on FormatException catch (e) {
      message(
        e.message == '16 MiB'
            ? t(
                'A importação ultrapassaria o limite de 16 MiB da biblioteca.',
                'This import would exceed the 16 MiB library limit.',
              )
            : t(
                'Escolha um arquivo de texto em UTF-8.',
                'Choose a UTF-8 text file.',
              ),
      );
    } catch (_) {
      message(
        t(
          'Não foi possível abrir o arquivo. Confira o acesso e escolha um texto em UTF-8.',
          'Could not open the file. Check access and choose a UTF-8 text file.',
        ),
      );
    }
  }

  Future<void> export(Entry row) async {
    final whole = row['book'] == 'root';
    final book = whole ? row : db.book;
    final rows = whole ? db.notes(row['id']).toList() : [row];
    if (rows.isEmpty) {
      message(
        t(
          'Este livro não tem notas ativas para exportar.',
          'This book has no active notes to export.',
        ),
      );
      return;
    }
    final key = whole ? 'bookFormat' : 'noteFormat';
    final kind = await menu(
      whole
          ? t('Exportar livro', 'Export book')
          : t('Exportar nota', 'Export note'),
      [
        for (final format in OutputFormat.values)
          (format.name, Icons.description_outlined, format.label),
      ],
      selected: db.prefs[key] ?? 'md',
    );
    if (kind == null || !mounted) return;
    final format = OutputFormat.values.byName(kind);
    var pageSize = db.prefs['pdfSize'] as String? ?? db.model;
    if (!pageModels.containsKey(pageSize) || pageSize == 'Manuscrito')
      pageSize = 'A4';
    var author = '';
    if (format == OutputFormat.pdf || format == OutputFormat.epub) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, update) => panel(
            ctx,
            format.label,
            p,
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  decoration: InputDecoration(
                    labelText: t('Autor (opcional)', 'Author (optional)'),
                  ),
                  onChanged: (v) => author = v.trim(),
                ),
                const SizedBox(height: 12),
                if (format == OutputFormat.pdf) ...[
                  Text(t('Papel', 'Paper size')),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final model in pageModels.keys.where(
                        (m) => m != 'Manuscrito',
                      ))
                        ChoiceChip(
                          label: Text(model),
                          selected: model == pageSize,
                          onSelected: (_) => update(() => pageSize = model),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(t('Salvar', 'Save')),
                ),
              ],
            ),
          ),
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    try {
      final name = db
          .exportName(row)
          .replaceFirst(RegExp(r'\.md$'), '.' + kind);
      final Entry args = {'name': name, 'mime': format.mime};
      if (format == OutputFormat.md) {
        args['text'] = rows.map(db.markdown).join('\n\n---\n\n');
      } else {
        args['bytes'] = await generateBook(
          format,
          db.title(row),
          db.portuguese(book) ? 'pt-BR' : 'en-US',
          [
            for (final r in rows)
              (title: db.title(r), text: r['body'] as String),
          ],
          author: author,
          pageSize: pageSize,
        );
      }
      if (!mounted) return;
      final result = await db.backend('export', args);
      if (result == true && mounted) {
        prefer(key, kind);
        if (format == OutputFormat.pdf) prefer('pdfSize', pageSize);
        message(format.label + t(' exportado.', ' exported.'));
      }
    } catch (_) {
      message(
        t(
          'Falha ao exportar. Verifique o espaço livre ou escolha outra pasta.',
          'Export failed. Check free space or choose a different folder.',
        ),
      );
    }
  }

  String modelLabel(String model) =>
      model == 'Manuscrito' ? t(model, 'Manuscript') : model;
  Future<void> models() async {
    final pick = await menu(t('Estimativa de páginas', 'Page estimate'), [
      for (final m in pageModels.entries)
        (
          m.key,
          Icons.description_outlined,
          modelLabel(m.key) +
              ' · ' +
              m.value.toString() +
              t(' palavras/pág.', ' words/page'),
        ),
    ], selected: db.model);
    if (!mounted || pick == null) return;
    prefer('model', pick);
    refresh();
  }

  Widget fontPicker(Palette palette) {
    final radius = BorderRadius.circular(10);
    final border = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: palette.border),
    );
    return ButtonTheme(
      alignedDropdown: true,
      child: DropdownButtonFormField<String>(
        initialValue: editorFont,
        isExpanded: true,
        dropdownColor: palette.dark
            ? Color.alphaBlend(
                palette.ink.withValues(alpha: .09),
                palette.paper,
              )
            : palette.side,
        borderRadius: radius,
        iconEnabledColor: palette.soft,
        decoration: InputDecoration(
          labelText: t('Fonte do editor', 'Editor Font'),
          labelStyle: TextStyle(color: palette.soft),
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: BorderSide(color: palette.accent),
          ),
        ),
        items: [
          for (final font in _editorFonts.entries)
            DropdownMenuItem(
              value: font.key,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  font.key == 'SourceSerif'
                      ? font.value + t(' (padrão)', ' (Default)')
                      : font.value,
                  style: TextStyle(
                    fontFamily: font.key,
                    fontSize: 17,
                    fontWeight: FontWeight.normal,
                    color: palette.ink,
                  ),
                ),
              ),
            ),
        ],
        onChanged: (font) {
          if (font == null || font == editorFont) return;
          prefer('editorFont', font);
          refresh();
        },
      ),
    );
  }

  Future<void> settings() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) {
          final palette = Palette(db.theme);
          Widget button(
            String id,
            IconData icon,
            String label, {
            bool language = false,
          }) {
            final selected = language
                ? id == (db.pt ? 'pt' : 'en')
                : db.theme == id;
            final color = selected ? palette.accent : palette.soft;
            return Expanded(
              child: Semantics(
                selected: selected,
                button: true,
                child: Material(
                  color: selected ? palette.active : palette.paper,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(
                      color: selected ? palette.accent : palette.border,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      if (selected) return;
                      prefer(language ? 'lang' : 'theme', id);
                      if (language) {
                        measure();
                        review();
                      }
                      widget.retheme();
                      update(() {});
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 5,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, size: 22, color: color),
                          const SizedBox(height: 6),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: 15,
                                color: selected ? palette.accent : palette.ink,
                                fontWeight: selected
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
              ),
            );
          }

          return panel(
            ctx,
            t('Configurações', 'Settings'),
            palette,
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    button(
                      'light',
                      Icons.light_mode_outlined,
                      t('Claro', 'Light'),
                    ),
                    const SizedBox(width: 8),
                    button(
                      'dark',
                      Icons.dark_mode_outlined,
                      t('Escuro', 'Dark'),
                    ),
                    const SizedBox(width: 8),
                    button('oled', Icons.contrast_outlined, 'OLED'),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    button('en', Icons.language, 'English', language: true),
                    const SizedBox(width: 8),
                    button('pt', Icons.language, 'Português', language: true),
                  ],
                ),
                const SizedBox(height: 18),
                fontPicker(palette),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                  secondary: Icon(
                    body.showMarkdown
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: palette.soft,
                  ),
                  title: Text(
                    t('Mostrar Markdown', 'Show Markdown'),
                    style: TextStyle(fontSize: 15, color: palette.ink),
                  ),
                  subtitle: Text(
                    t(
                      'Exibir os símbolos de formatação',
                      'Display formatting markers',
                    ),
                    style: TextStyle(fontSize: 13, color: palette.soft),
                  ),
                  value: body.showMarkdown,
                  onChanged: (show) {
                    body.showMarkdown = show;
                    prefer('showMarkdown', show ? 'yes' : 'no');
                    update(() {});
                  },
                ),
                const SizedBox(height: 10),
                ListTile(
                  leading: Icon(Icons.tune, color: palette.soft),
                  title: Text(t('Escrita', 'Writing')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: writing,
                ),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      foregroundColor: palette.ink,
                      side: BorderSide(color: palette.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: shortcutsMenu,
                    icon: Icon(
                      Icons.keyboard_outlined,
                      size: 21,
                      color: palette.soft,
                    ),
                    label: Text(t('Atalhos', 'Shortcuts')),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget panel(
    BuildContext ctx,
    String heading,
    Palette palette,
    Widget content, {
    bool locked = false,
  }) {
    final short = _shortDialog(ctx);
    return AlertDialog(
      backgroundColor: palette.paper,
      surfaceTintColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: 16,
        vertical: short ? 4 : 12,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      titlePadding: short
          ? const EdgeInsets.only(left: 18, right: 6)
          : const EdgeInsets.fromLTRB(22, 14, 10, 8),
      title: Row(
        children: [
          Expanded(
            child: Text(
              heading,
              maxLines: short ? 1 : 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'SourceSerif',
                fontWeight: FontWeight.bold,
                fontSize: short ? 18 : 24,
                color: palette.ink,
              ),
            ),
          ),
          IconButton(
            tooltip: t('Fechar', 'Close'),
            onPressed: locked ? null : () => Navigator.pop(ctx),
            icon: Icon(Icons.close, color: palette.soft, size: 21),
          ),
        ],
      ),
      contentPadding: short
          ? const EdgeInsets.fromLTRB(18, 0, 18, 4)
          : const EdgeInsets.fromLTRB(18, 6, 18, 20),
      content: SizedBox(
        width: 375,
        child: SingleChildScrollView(child: content),
      ),
    );
  }

  Future<void> shortcutsMenu() async {
    final bindings = [
      ('Ctrl+P', t('Ir para capítulo', 'Go to chapter')),
      ('Ctrl+F', t('Localizar e substituir', 'Find and replace')),
      ('Ctrl+B', t('Negrito', 'Bold')),
      ('Ctrl+I', t('Itálico', 'Italic')),
      ('Ctrl+K', 'Link'),
      ('Ctrl+Z', t('Desfazer', 'Undo')),
      ('Ctrl+Shift+Z', t('Refazer', 'Redo')),
      ('Ctrl+S', t('Salvar', 'Save')),
      ('Ctrl+O', t('Importar', 'Import')),
      ('Ctrl+Shift+S', t('Exportar', 'Export')),
      ('Ctrl+Shift+N', t('Nova nota', 'New note')),
      ('Ctrl+Shift+L', t('Biblioteca', 'Library')),
      ('Ctrl+Shift+F', t('Modo foco', 'Focus mode')),
      ('Ctrl+,', t('Configurações', 'Settings')),
      if (Platform.isLinux) ('Ctrl+Q', t('Salvar e sair', 'Save and quit')),
      ('Esc', t('Voltar', 'Back')),
    ];
    await showDialog<void>(
      context: context,
      builder: (ctx) => panel(
        ctx,
        t('Atalhos', 'Shortcuts'),
        p,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (keys, label) in bindings)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
                child: Row(
                  children: [
                    Expanded(child: Text(label)),
                    const SizedBox(width: 8),
                    Text(keys, style: TextStyle(color: p.soft)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  String archiveDetail(Entry row) {
    if (row['book'] == 'root') {
      final n = db.items.where((r) => r['book'] == row['id']).length;
      return t('Livro', 'Book') +
          ' · ' +
          n.toString() +
          (n == 1 ? t(' nota', ' note') : t(' notas', ' notes'));
    }
    final parent = db.items.firstWhere((r) => r['id'] == row['book']);
    return t('Nota', 'Note') + ' · ' + db.title(parent);
  }

  Future<bool> confirmDelete(Entry row) async {
    final name = db.title(row);
    final book = row['book'] == 'root';
    final count = book
        ? db.items.where((r) => r['book'] == row['id']).length
        : 0;
    final impact = book && count > 0
        ? (count == 1
              ? t(
                  'A única nota deste livro também será excluída.',
                  'The one note in this book will also be deleted.',
                )
              : t(
                  'As $count notas deste livro também serão excluídas, inclusive as arquivadas.',
                  'All $count notes in this book will also be deleted, including archived notes.',
                ))
        : '';
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: p.paper,
            scrollable: true,
            insetPadding: _shortDialog(ctx) ? const EdgeInsets.all(4) : null,
            actionsPadding: _shortDialog(ctx)
                ? const EdgeInsets.symmetric(horizontal: 8)
                : null,
            title: Text(
              book
                  ? t(
                      'Excluir livro permanentemente?',
                      'Permanently delete book?',
                    )
                  : t(
                      'Excluir nota permanentemente?',
                      'Permanently delete note?',
                    ),
            ),
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                if (impact.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(impact),
                ],
                const SizedBox(height: 10),
                Text(
                  t(
                    'Não é possível desfazer. A exclusão será enviada aos outros aparelhos na próxima sincronização.',
                    'This cannot be undone. The deletion will be sent to other devices on the next sync.',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                autofocus: true,
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(t('Cancelar', 'Cancel')),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(ctx).colorScheme.error,
                  foregroundColor: Theme.of(ctx).colorScheme.onError,
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(t('Excluir permanentemente', 'Delete permanently')),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> archiveMenu() async {
    bool deleting = false;
    String? error;
    final restore = await showDialog<Entry>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) {
          final rows = db.archived.toList();
          Future<void> remove(Entry row) async {
            if (!await confirmDelete(row) || !ctx.mounted) return;
            update(() {
              deleting = true;
              error = null;
            });
            try {
              await db.deleteArchived(row);
              folded.remove(row['id']);
              refresh();
              checkMirror();
            } catch (e) {
              error =
                  t('Não foi possível excluir. ', 'Could not delete. ') +
                  storageError(e);
            } finally {
              if (ctx.mounted) update(() => deleting = false);
            }
          }

          return PopScope(
            canPop: !deleting,
            child: panel(
              ctx,
              t('Arquivo', 'Archive'),
              p,
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (rows.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      child: Text(
                        t('Arquivo vazio', 'Empty archive'),
                        style: TextStyle(color: p.soft),
                      ),
                    ),
                  if (error != null)
                    Text(
                      error!,
                      style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                    ),
                  for (final row in rows)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Icon(
                            row['book'] == 'root'
                                ? Icons.menu_book_outlined
                                : Icons.description_outlined,
                            size: 19,
                            color: p.soft,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  db.title(row),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 2,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: p.ink,
                                  ),
                                ),
                                Text(
                                  archiveDetail(row),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                  style: TextStyle(fontSize: 13, color: p.soft),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: t('Restaurar', 'Restore'),
                            icon: Icon(
                              Icons.unarchive_outlined,
                              color: p.accent,
                              size: 21,
                            ),
                            onPressed: deleting
                                ? null
                                : () => Navigator.pop(ctx, row),
                          ),
                          IconButton(
                            tooltip: t(
                              'Excluir permanentemente',
                              'Delete permanently',
                            ),
                            icon: Icon(
                              Icons.delete_outline,
                              color: Theme.of(ctx).colorScheme.error,
                              size: 21,
                            ),
                            onPressed: deleting ? null : () => remove(row),
                          ),
                        ],
                      ),
                    ),
                  if (deleting) const LinearProgressIndicator(),
                ],
              ),
              locked: deleting,
            ),
          );
        },
      ),
    );
    if (!mounted || restore == null) return;
    db.restore(restore);
    folded.remove(restore['id']);
    open(db.current);
  }

  String? get syncService => providers.contains(db.prefs['syncService'])
      ? db.prefs['syncService']
      : null;
  bool get automatic =>
      syncService != null &&
      db.prefs['syncAuto'] == syncService &&
      db.prefs['syncKind'] == 'direct';

  void clearDestination() {
    syncTimer?.cancel();
    for (final key in [
      'syncAuto',
      'syncService',
      'syncVersion',
      'syncTime',
      'syncKind',
    ]) {
      prefer(key, '');
    }
    syncNotice = null;
  }

  void synced(String service, bool direct) {
    final kind = direct ? 'direct' : 'folder';
    if (service != syncService || kind != db.prefs['syncKind'])
      prefer('syncAuto', '');
    prefer('syncService', service);
    prefer('syncKind', kind);
    prefer('syncVersion', db.version);
    prefer('syncTime', DateTime.now().toLocal().toString().substring(0, 16));
    syncRetries = 0;
    syncNotice = null;
    if (db.newConflicts > 0) {
      prefer('syncAuto', '');
      syncNotice = t(
        'Há cópias em conflito. Revise antes de reativar a sincronização automática.',
        'Conflicting copies. Review before enabling automatic sync again.',
      );
    }
  }

  void planSync({int seconds = 10}) {
    syncTimer?.cancel();
    if (automatic) syncTimer = Timer(Duration(seconds: seconds), automaticSync);
  }

  bool get readyForExchange =>
      mounted &&
      !busy &&
      !choosingSync &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
      ModalRoute.of(context)?.isCurrent == true &&
      body.value.composing.isCollapsed;

  Future<void> automaticSync() async {
    if (!mounted || !automatic || autoRunning) return;
    if (!readyForExchange) {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed)
        planSync();
      return;
    }
    final service = syncService!;
    autoRunning = true;
    try {
      await db.save();
      if (!mounted || db.dirty) {
        if (mounted) planSync();
        return;
      }
      final version = db.version;
      final remote = await connectCloud(service, silent: true);
      if (!mounted || remote == null) return;
      final snapshot = await db.backend('cloudState', {});
      if (snapshot['version'] != version) {
        planSync();
        return;
      }
      // A slow network must never hold the local save queue.
      final rows = await exchangeCloud(
        remote,
        List<Entry>.from(snapshot['items']),
        snapshot['device'],
        requirePrevious: true,
      );
      if (!mounted) return;
      if (!readyForExchange ||
          !automatic ||
          db.dirty ||
          db.version != version) {
        planSync();
        return;
      }
      final confirmed = await db.sync('received', {
        'items': rows,
      }, expectedVersion: version);
      if (!mounted) return;
      if (confirmed || db.current != _attached) open(db.current);
      if (confirmed) {
        synced(service, true);
        if (db.newConflicts > 0) message(syncNotice!);
      } else {
        planSync();
      }
    } catch (error) {
      if (!mounted) return;
      final transient =
          error is SocketException ||
          error is TimeoutException ||
          error is HttpException ||
          error is CloudFailure &&
              ['network', 'limit', 'rate', 'server'].contains(error.code);
      syncNotice = cloudError(error);
      if (transient && syncRetries < 4) {
        planSync(seconds: 30 << syncRetries++);
      } else {
        prefer('syncAuto', '');
        syncNotice =
            t('Sincronização automática pausada. ', 'Automatic sync paused. ') +
            syncNotice!;
        message(syncNotice!);
      }
    } finally {
      autoRunning = false;
      if (mounted && db.dirty) planSync();
    }
  }

  Future<void> syncMenu() async {
    if (autoRunning) {
      message(t('Sincronizando…', 'Sync in progress…'));
      return;
    }
    if (choosingSync || busy) return;
    choosingSync = true;
    try {
      await pickSync();
    } finally {
      choosingSync = false;
    }
  }

  Future<void> pickSync({bool useLast = false}) async {
    final last = syncService;
    final folder = db.prefs['syncKind'] == 'folder';
    final conflicts = [
      for (final book in db.books)
        for (final row in db.notes(book['id']))
          if ((row['id'] as String).startsWith('c-')) row,
    ];
    final choice = useLast && last != null
        ? 'now'
        : await menu(
            t('Sincronizar', 'Sync'),
            [
              if (last != null) ...[
                (
                  'now',
                  Icons.sync,
                  t('Sincronizar agora', 'Sync now') + ' · ' + last,
                ),
                if (!folder)
                  (
                    'auto',
                    automatic
                        ? Icons.check_box_outlined
                        : Icons.check_box_outline_blank,
                    t(
                      'Automática ao abrir e após pausas',
                      'Automatic on open and after pauses',
                    ),
                  ),
                (
                  'manage',
                  Icons.settings_outlined,
                  t('Alterar conexão', 'Change connection'),
                ),
                ('disconnect', Icons.link_off, t('Desconectar', 'Disconnect')),
              ],
              if (conflicts.isNotEmpty)
                (
                  'conflicts',
                  Icons.difference_outlined,
                  t('Revisar cópias', 'Review copies'),
                ),
              ('bt', Icons.bluetooth, 'Bluetooth'),
              for (final name in providers) (name, Icons.cloud_outlined, name),
            ],
            description: [
              if (last != null)
                (folder ? t('Pasta', 'Folder') : t('Nuvem', 'Cloud')) +
                    ' · ' +
                    (db.prefs['syncTime'] ?? ''),
              if (last != null &&
                  (db.dirty || db.version != db.prefs['syncVersion']))
                t('Alterações locais pendentes', 'Local changes pending'),
              if (syncNotice != null) syncNotice!,
              t(
                'A troca inclui livros, notas arquivadas e exclusões.',
                'Sync includes books, archived notes and deletions.',
              ),
            ].join('\n'),
          );
    if (choice == null || !mounted) return;
    if (choice == 'conflicts') {
      final id = await menu(t('Revisar cópias', 'Review copies'), [
        for (final r in conflicts)
          (r['id'] as String, Icons.description_outlined, db.title(r)),
      ]);
      if (id != null && mounted)
        open(conflicts.firstWhere((e) => e['id'] == id));
      return;
    }
    if (choice == 'disconnect') {
      try {
        await forgetAccount(last!);
      } catch (e) {
        message(cloudError(e));
      }
      return;
    }
    if (choice == 'auto') {
      prefer('syncAuto', automatic ? '' : last!);
      syncRetries = 0;
      planSync();
      message(
        automatic
            ? t('Sincronização automática ativada.', 'Automatic sync enabled.')
            : t('Sincronização manual.', 'Manual sync.'),
      );
      return;
    }
    final service = choice == 'now' || choice == 'manage' ? last! : choice;
    var direct = false, custom = false;
    try {
      final Entry fields = {};
      if (service == 'bt') {
        final devices = Map<String, String>.from(
          await db.backend('paired', {}),
        );
        if (!mounted) return;
        final address = await menu(
          'Bluetooth',
          [
            for (final d in devices.entries)
              (d.key, Icons.devices, d.value + ' · ' + d.key),
          ],
          description: devices.isEmpty
              ? t(
                  'Ative o Bluetooth e pareie os aparelhos no sistema.',
                  'Enable Bluetooth and pair both devices in system settings.',
                )
              : t(
                  'Selecione o outro aparelho pareado.',
                  'Select the paired device.',
                ),
        );
        if (!mounted || address == null) return;
        final mode = await menu(
          devices[address]!,
          [
            if (!touch)
              (
                'android',
                Icons.phone_android,
                t('Conectar ao Android', 'Connect to Android'),
              ),
            ('listen', Icons.bluetooth_connected, t('Receber', 'Receive')),
            if (!touch)
              (
                'connect',
                Icons.computer,
                t('Conectar ao Linux', 'Connect to Linux'),
              ),
          ],
          description: touch
              ? t(
                  'Toque em Receber. No computador, escolha Conectar ao Android em até 60 segundos.',
                  'Tap Receive. Choose Connect to Android on the computer within 60 seconds.',
                )
              : t(
                  'Escolha Receber no outro aparelho antes de conectar. A troca funciona nos dois sentidos.',
                  'Choose Receive on the other device first. Sync works both ways.',
                ),
        );
        if (mode == null || !mounted) return;
        if (mode == 'listen') {
          peerWait = PeerWait(refresh);
          fields['wait'] = peerWait;
        }
        fields.addAll({
          'address': address,
          'listen': mode == 'listen',
          'android': mode == 'android',
        });
      } else {
        final action = choice == 'now'
            ? (folder ? 'sync' : 'direct')
            : await cloudMenu(service);
        if (action == null || !mounted) return;
        if (action == 'forget') {
          await forgetAccount(service);
          return;
        }
        custom = action == 'advanced';
        direct = action == 'direct' || custom;
        if (!direct) {
          final folder = action == 'sync'
              ? db.prefs[service]
              : await db.backend('directory', {});
          if (!mounted || folder == null) return;
          fields['folder'] = folder;
        }
        final changing =
            last != null &&
            (last != service ||
                direct == folder ||
                custom ||
                action == 'directory');
        if (choice != 'now' && (!direct || changing)) {
          final ok = await menu(
            service,
            [
              (
                'yes',
                Icons.sync,
                direct
                    ? t('Continuar', 'Continue')
                    : t('Confirmar e sincronizar', 'Confirm and sync'),
              ),
              if (changing)
                (
                  'backup',
                  Icons.save_alt,
                  t(
                    'Salvar cópia local antes de sincronizar',
                    'Save a local copy before syncing',
                  ),
                ),
              if (changing &&
                  (db.dirty || db.version != db.prefs['syncVersion']))
                (
                  'previous',
                  Icons.sync,
                  t(
                    'Sincronizar destino anterior primeiro',
                    'Sync previous destination first',
                  ),
                ),
            ],
            description: [
              if (!direct) fields['folder'] as String,
              if (changing)
                t(
                  'Ao trocar de destino, faça uma cópia antes. Uma nova conexão pode usar outra pasta.',
                  'Back up before switching. A new connection may use a different folder.',
                ),
              t(
                'Todos os livros, itens arquivados e exclusões serão sincronizados.',
                'All books, archived items and deletions will sync.',
              ),
            ].join('\n'),
          );
          if (!mounted || ok == null) return;
          if (ok == 'previous') {
            await pickSync(useLast: true);
            return;
          }
          if (ok == 'backup') {
            if (!await save() || !mounted) return;
            final snapshot = await db.backend('backup', {});
            if (!mounted) return;
            final result = await db.backend('export', {
              'bytes': snapshot,
              'name': 'Folio-library.json',
              'mime': 'application/json',
            });
            if (!mounted || result != true) return;
          }
          if (automatic && (custom || last != service || direct == folder))
            prefer('syncAuto', '');
        }
      }
      if (scaffold.currentState!.isDrawerOpen)
        scaffold.currentState!.closeDrawer();
      FocusScope.of(context).unfocus();
      bluetoothBusy = service == 'bt';
      busy = true;
      refresh();
      if (!await save() || !mounted) return;
      if (direct) {
        CloudFiles? client;
        if (choice == 'now') {
          try {
            client = await connectCloud(service, silent: true);
            fields['requirePrevious'] = true;
          } on CloudFailure catch (error) {
            if (!['auth', 'client', 'google'].contains(error.code)) rethrow;
            if (!mounted) return;
            prefer('syncAuto', '');
          }
        }
        if (!mounted) return;
        client ??= await connectCloud(service, custom: custom);
        if (!mounted || client == null) return;
        fields['remote'] = client;
      }
      final confirmed = await db.sync(
        service == 'bt'
            ? 'bluetooth'
            : direct
            ? 'cloud'
            : 'folder',
        fields,
      );
      if (!mounted) return;
      if (direct && service == mega) megaSession = true;
      if (db.newConflicts > 0 && automatic) prefer('syncAuto', '');
      if (service != 'bt' && confirmed) {
        if (!direct) prefer(service, fields['folder']);
        synced(service, direct);
      }
      open(db.current);
      final status = confirmed
          ? t('Sincronização concluída.', 'Sync complete.')
          : t(
              'Salvo neste aparelho. Repita a sincronização para confirmar a outra cópia.',
              'Saved on this device. Sync again to confirm the other copy.',
            );
      final conflicts = db.newConflicts;
      message(
        conflicts == 0
            ? status
            : status +
                  t(
                    ' Confira as versões com (2) no título.',
                    ' Review the versions marked (2) in the title.',
                  ),
      );
      checkMirror();
    } on SyncCancelled {
      message(t('Espera cancelada.', 'Stopped waiting.'));
    } catch (e) {
      if (direct && service == mega) {
        // Match the sign-in prompt to the native session, including errors
        // after a successful login (for example an invalid snapshot).
        try {
          await megaCall({'Op': 'forget'});
          megaSession = false;
        } catch (_) {
          // Preserve the option to forget the connection if cleanup failed.
          megaSession = true;
        }
      }
      syncNotice = direct
          ? cloudError(e)
          : t('Última tentativa falhou.', 'Last attempt failed.');
      message(
        direct || e is CloudFailure
            ? cloudError(e)
            : service == 'bt'
            ? bluetoothError(e)
            : e is FormatException && e.message != '16 MiB'
            ? t(
                'Cópia inválida. Confira os arquivos .folio na pasta e sincronize novamente.',
                'Invalid copy. Check the .folio files in the folder and sync again.',
              )
            : t('Falha na sincronização. ', 'Sync failed. ') + storageError(e),
      );
    } finally {
      busy = false;
      bluetoothBusy = false;
      peerWait = null;
      refresh();
    }
  }

  String bluetoothError(Object error) {
    if (error is TimeoutException ||
        error is PlatformException && error.code == 'timeout') {
      return t(
        'O tempo de espera acabou. Toque em Receber e conecte novamente.',
        'The wait timed out. Select Receive and reconnect.',
      );
    }
    if (error is PlatformException && error.code == 'permission') {
      return t(
        'Permita o acesso a dispositivos próximos nos ajustes do Android.',
        'Allow Nearby devices in Android settings.',
      );
    }
    if (error is FormatException && error.message == '16 MiB') {
      return t(
        'A biblioteca ultrapassou 16 MiB.',
        'The library exceeds 16 MiB.',
      );
    }
    return t(
      'Não foi possível confirmar a troca. Confira o Bluetooth e o pareamento e sincronize novamente.',
      'Could not confirm the transfer. Check Bluetooth and pairing, then sync again.',
    );
  }
}
