part of '../main.dart';

extension ReviewControls on _DeskState {
  List<String> get categories => [
    t('Substantivos', 'Nouns'),
    t('Pronomes', 'Pronouns'),
    t('Verbos', 'Verbs'),
    t('Advérbios', 'Adverbs'),
    t('Adjetivos', 'Adjectives'),
    t('Conjunções', 'Conjunctions'),
    t('Artigos', 'Articles'),
  ];
  List<(String, String)> get problems => [
    (
      t('Clichês', 'Clichés'),
      t('Expressões muito usadas.', 'Familiar stock phrases.'),
    ),
    (
      t('Palavras de preenchimento', 'Filler Words'),
      t(
        'Veja se a frase funciona sem elas.',
        'Try reading the sentence without them.',
      ),
    ),
    (
      t('Voz passiva', 'Passive Voice'),
      t(
        'Possível combinação de auxiliar e particípio.',
        'Possible auxiliary and past participle pairs.',
      ),
    ),
    (
      t('Pronomes vagos', 'Loose Pronouns'),
      t('Referentes ausentes ou ambíguos.', 'Missing or ambiguous references.'),
    ),
    (
      t('Confusões frequentes', 'Commonly Misused'),
      t(
        'Toque em cada termo para comparar os usos.',
        'Tap a word to compare common uses.',
      ),
    ),
    (
      t('Ilusões lexicais', 'Lexical Illusions'),
      t(
        'Palavras ou trechos duplicados em sequência.',
        'Accidentally doubled words or phrases.',
      ),
    ),
    (
      'SVO',
      t(
        'Sujeito, verbo e objeto. Use o filtro da barra para ver só o início das frases.',
        'Subject, verb and object. Use the toolbar filter to check sentence openings only.',
      ),
    ),
    (
      t('Filtros de percepção', 'Filter words'),
      t(
        'Sugestão opcional. Experimente narrar a percepção diretamente.',
        'Optional. Try describing what the character perceives directly.',
      ),
    ),
    (
      t('Redundâncias', 'Redundancies'),
      t(
        'Sugestão opcional. A ênfase é intencional?',
        'Optional. Is the extra emphasis intentional?',
      ),
    ),
    (
      t('Inícios repetidos', 'Repeated openings'),
      t(
        'Sugestão opcional. Três frases seguidas começam com a mesma palavra.',
        'Optional. Three consecutive sentences start with the same word.',
      ),
    ),
  ];
  List<(String, String)> get lengths => [
    (t('Longas', 'Long'), t('30 palavras ou mais.', '30 words or more.')),
    (t('Curtas', 'Short'), t('Até 5 palavras.', 'Up to 5 words.')),
    (
      t('Mais longas', 'Longest'),
      t('As de maior extensão na nota.', 'The longest sentences in this note.'),
    ),
    (
      t('Mais curtas', 'Shortest'),
      t(
        'As de menor extensão na nota.',
        'The shortest sentences in this note.',
      ),
    ),
    (
      t('Mesma extensão', 'Same length'),
      t(
        'Frases consecutivas com o mesmo número de palavras.',
        'Consecutive sentences with equal word counts.',
      ),
    ),
    (
      t('Ritmo uniforme', 'Even rhythm'),
      t(
        'Três frases seguidas com variação de até duas palavras.',
        'Three sentences in a row differing by at most two words.',
      ),
    ),
    (
      t('Parágrafos longos', 'Long paragraphs'),
      t('120 palavras ou mais.', '120 words or more.'),
    ),
    (
      t('Parágrafos curtos', 'Short paragraphs'),
      t('Até 10 palavras.', 'Up to 10 words.'),
    ),
    (
      t('Ritmo dos parágrafos', 'Paragraph rhythm'),
      t(
        'Três parágrafos de tamanho semelhante.',
        'Three consecutive paragraphs of similar length.',
      ),
    ),
  ];
  String get issueTitle => t('Possíveis problemas', 'Potential Issues');
  String get lengthTitle => t('Extensão das frases', 'Sentence length');
  String get readingTitle => t('Facilidade de leitura', 'Reading ease');

  String get scoreText =>
      reading?.score?.clamp(0, 100).round().toString() ?? '—';
  String get level {
    final score = reading?.score?.round();
    if (score == null) return t('Sem dados', 'No data');
    if (db.reviewPt) {
      if (score >= 75) return t('Muito fácil', 'Very easy');
      if (score >= 50) return t('Fácil', 'Easy');
      if (score >= 25) return t('Difícil', 'Difficult');
      return t('Muito difícil', 'Very difficult');
    }
    if (score >= 90) return t('Muito fácil', 'Very easy');
    if (score >= 80) return t('Fácil', 'Easy');
    if (score >= 70) return t('Relativamente fácil', 'Fairly easy');
    if (score >= 60) return t('Normal', 'Standard');
    if (score >= 50) return t('Relativamente difícil', 'Fairly difficult');
    if (score >= 30) return t('Difícil', 'Difficult');
    return t('Muito difícil', 'Very difficult');
  }

  void readingDetails() {
    final stats = reading;
    String count(int n, String pt, String en) =>
        '$n ${t(pt, en)}${n == 1 ? '' : 's'}';
    showDialog<void>(
      context: context,
      builder: (ctx) => panel(
        ctx,
        readingTitle,
        p,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Flesch  $scoreText / 100  ·  ' + level,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w600,
                color: p.accent,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              t(
                'Quanto maior o índice, mais fácil tende a ser a leitura. A estimativa usa a média de palavras por frase e de sílabas por palavra.',
                'Higher scores suggest easier reading. The estimate uses the average words per sentence and syllables per word.',
              ),
              style: TextStyle(color: p.ink, height: 1.45),
            ),
            const SizedBox(height: 14),
            if (stats != null && stats.wordCount < 100)
              Text(
                t(
                  'Amostra curta. Abaixo de 100 palavras, uma frase pode mudar bastante o índice.',
                  'Short sample. Below 100 words, one sentence can shift the score considerably.',
                ),
                style: TextStyle(color: p.accent),
              ),
            if (stats != null) ...[
              Text(
                [
                  count(stats.wordCount, 'palavra', 'word'),
                  count(stats.sentenceCount, 'frase', 'sentence'),
                  count(stats.syllableCount, 'sílaba', 'syllable'),
                ].join('  ·  '),
                style: TextStyle(color: p.soft),
              ),
              const SizedBox(height: 10),
            ],
            Text(
              t(
                'A separação automática de frases e sílabas é aproximada. O resultado pode variar bastante em textos curtos.',
                'Sentence and syllable counts are approximate. Scores can vary widely for short passages.',
              ),
              style: TextStyle(fontSize: 13, color: p.soft),
            ),
          ],
        ),
      ),
    );
  }

  Widget footer(double width, bool short) {
    final items = [
      (Icons.spellcheck, t('Ortografia e gramática', 'Spelling and grammar')),
      (Icons.copy_outlined, t('Repetições', 'Repetitions')),
      (Icons.style_outlined, t('Classes', 'Word classes')),
      (Icons.manage_search_outlined, issueTitle),
      (Icons.stacked_bar_chart_outlined, lengthTitle),
    ];
    final wide = width >= 1000;
    final stacked = width < 555 && !short;
    final compact = width < 555 && short;
    final pages = (wordCount / pageModels[db.model]!).ceil();
    final count =
        wordCount.toString() +
        (compact
            ? ''
            : wordCount == 1
            ? t(' palavra', ' word')
            : t(' palavras', ' words'));
    final estimate =
        '≈ $pages ' +
        (pages == 1 ? t('página', 'page') : t('páginas', 'pages')) +
        ' · ' +
        modelLabel(db.model);
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, action) in items.indexed)
          control(
            action.$1,
            action.$2,
            () => chooseTool(i),
            label: wide,
            active: tool == i,
          ),
      ],
    );
    final style = TextStyle(fontSize: 13, color: p.soft);
    // Scale only the label. Preserve each button's full tap area when a
    // longer translation or a large count needs to fit into a narrow footer.
    Widget stat(
      String hint,
      VoidCallback action,
      List<Widget> children, {
      int flex = 3,
    }) => Flexible(
      flex: flex,
      child: Tooltip(
        message: hint,
        child: InkWell(
          onTap: action,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            constraints: BoxConstraints(
              minHeight: buttonSize,
              minWidth: buttonSize,
            ),
            padding: EdgeInsets.symmetric(horizontal: compact ? 3 : 7),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(mainAxisSize: MainAxisSize.min, children: children),
              ),
            ),
          ),
        ),
      ),
    );
    final stats = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        stat(t('Contagem de palavras', 'Word count'), wordDetails, [
          if (compact) const Icon(Icons.notes, size: 16),
          Text(count, style: style),
        ]),
        stat('$readingTitle · $level', readingDetails, [
          Icon(Icons.speed_outlined, size: 16, color: p.accent),
          const SizedBox(width: 5),
          Text(
            compact ? scoreText : 'Flesch $scoreText',
            style: style.copyWith(color: p.accent, fontWeight: FontWeight.w600),
          ),
        ]),
        if (!compact)
          stat(t('Estimativa de páginas', 'Page estimate'), models, [
            Text(estimate, style: style),
            Icon(Icons.expand_more, size: 16, color: p.soft),
          ], flex: 4),
      ],
    );
    return TextFieldTapRegion(
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: width < 600 ? 4 : 15,
          vertical: short || stacked ? 0 : 8,
        ),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: p.border)),
        ),
        child: stacked
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(fit: BoxFit.scaleDown, child: actions),
                  stats,
                ],
              )
            : Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(fit: BoxFit.scaleDown, child: actions),
                    ),
                  ),
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth:
                          width *
                          (compact
                              ? .36
                              : wide
                              ? .33
                              : .53),
                    ),
                    child: stats,
                  ),
                ],
              ),
      ),
    );
  }

  Widget swatch(int tone) => Container(
    width: 11,
    height: 11,
    decoration: BoxDecoration(
      color: reviewColor(tone, p.dark, strong: true),
      shape: BoxShape.circle,
    ),
  );

  Future<void> chooseClasses() async {
    final draft = classes.toSet();
    final apply = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => panel(
          ctx,
          t('Classes de palavras', 'Word classes'),
          p,
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t(
                  'Categorias aproximadas. Uma palavra pode pertencer a mais de uma classe.',
                  'Approximate categories. A word can belong to more than one class.',
                ),
                style: TextStyle(color: p.soft),
              ),
              Row(
                children: [
                  TextButton(
                    onPressed: () =>
                        update(() => draft.addAll(WordClass.values)),
                    child: Text(t('Todas', 'All')),
                  ),
                  TextButton(
                    onPressed: () => update(draft.clear),
                    child: Text(t('Limpar', 'Clear')),
                  ),
                ],
              ),
              for (final pos in WordClass.values)
                CheckboxListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                  dense: true,
                  secondary: swatch(pos.index),
                  title: Text(
                    categories[pos.index],
                    style: TextStyle(fontSize: 16, color: p.ink),
                  ),
                  value: draft.contains(pos),
                  onChanged: (value) => update(() {
                    if (value == true) {
                      draft.add(pos);
                    } else {
                      draft.remove(pos);
                    }
                  }),
                ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: draft.isEmpty
                      ? null
                      : () => Navigator.pop(ctx, true),
                  child: Text(t('Aplicar', 'Apply')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (apply != true || !mounted) return;
    classes = draft;
    review();
  }

  Future<void> repeatScope() async {
    final scope = await menu(
      t('Distância entre repetições', 'Repetition distance'),
      [
        (
          'chapter',
          Icons.description_outlined,
          t('Todo o capítulo', 'Whole chapter'),
        ),
        ('paragraph', Icons.notes, t('Mesmo parágrafo', 'Same paragraph')),
        for (final n in ['50', '100', '250'])
          (n, Icons.straighten, n + t(' palavras', ' words')),
      ],
      selected: db.prefs['repeatScope'] ?? 'chapter',
    );
    if (!mounted || scope == null) return;
    prefer('repeatScope', scope);
    review();
  }

  Future<void> chooseFilter() async {
    final isIssue = tool == 3;
    final options = isIssue ? problems : lengths;
    final current = isIssue ? issue.index : lengthFilter.index;
    final picked = await showDialog<int>(
      context: context,
      builder: (ctx) => panel(
        ctx,
        isIssue ? issueTitle : lengthTitle,
        p,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, option) in options.indexed)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                selected: current == i,
                selectedTileColor: p.active,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                leading: isIssue ? swatch(i) : null,
                title: Text(
                  option.$1,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  option.$2,
                  style: TextStyle(color: p.soft, fontSize: 13),
                ),
                trailing: current == i
                    ? Icon(Icons.check, size: 19, color: p.accent)
                    : null,
                onTap: () => Navigator.pop(ctx, i),
              ),
          ],
        ),
      ),
    );
    if (!mounted || picked == null) return;
    if (isIssue) {
      issue = Issue.values[picked];
    } else {
      lengthFilter = LengthFilter.values[picked];
    }
    review();
  }

  Widget resultOptions(double width, double labels) {
    if (tool == 0) {
      return control(
        Icons.info_outline,
        t('Como funciona a revisão', 'About proofreading'),
        () => menu(
          t('Ortografia e gramática', 'Spelling and grammar'),
          [],
          description: t(
            'Vermelho indica ortografia. Azul indica possíveis problemas de concordância, pontuação ou construção. Selecione um resultado para ver as sugestões. O UDPipe e as regras locais funcionam offline e podem falhar.',
            'Red marks spelling. Blue marks possible agreement, punctuation or phrasing issues. Select a result to see suggestions. UDPipe and local rules work offline and may miss errors.',
          ),
        ),
      );
    }
    if (tool == 1) {
      final hide = db.prefs['hideCommon'] != 'no';
      final group = db.prefs['groupForms'] == 'yes';
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          control(
            Icons.straighten,
            t('Distância entre repetições', 'Repetition distance'),
            repeatScope,
            active: (db.prefs['repeatScope'] ?? 'chapter') != 'chapter',
          ),
          control(
            hide ? Icons.filter_alt : Icons.filter_alt_off_outlined,
            t('Ocultar palavras comuns', 'Hide common words'),
            () {
              prefer('hideCommon', hide ? 'no' : 'yes');
              review();
            },
            active: hide,
            label: labels > 650,
          ),
          control(
            Icons.account_tree_outlined,
            t('Agrupar flexões', 'Group word forms'),
            () {
              prefer('groupForms', group ? 'no' : 'yes');
              review();
            },
            active: group,
            label: labels > 900,
          ),
        ],
      );
    }
    final label = tool == 2
        ? classes.length == WordClass.values.length
              ? t('Todas as classes', 'All classes')
              : classes.length == 1
              ? categories[classes.first.index]
              : classes.length.toString() + t(' classes', ' classes')
        : tool == 3
        ? problems[issue.index].$1
        : lengths[lengthFilter.index].$1;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: math.min(250, width * .42)),
      child: TextButton(
        onPressed: tool == 2 ? chooseClasses : chooseFilter,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            const Icon(Icons.expand_more, size: 17),
          ],
        ),
      ),
    );
  }

  Widget chip(Finding match, double width) {
    final selected = match.word == isolated;
    final muted = isolated != null && !selected;
    final name = match.label ?? match.word;
    final total = match.ranges.length;
    final hint = tool == 2 ? categories[match.tone] : match.note ?? match.word;
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(right: 6),
        child: Tooltip(
          message: hint,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: math.min(260, width * .40)),
            child: TextButton(
              onPressed: () => reveal(match),
              style: TextButton.styleFrom(
                backgroundColor: muted || tool == 0
                    ? p.side
                    : reviewColor(match.tone, p.dark),
                foregroundColor: muted ? p.soft : p.ink,
                side: selected ? BorderSide(color: p.accent, width: 1.5) : null,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(7),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (tool == 0) ...[
                    Icon(
                      match.note == null ? Icons.spellcheck : Icons.edit_note,
                      size: 17,
                      color: match.note == null
                          ? const Color(0xffd55850)
                          : const Color(0xff448ecc),
                    ),
                    const SizedBox(width: 5),
                  ],
                  Flexible(
                    child: Text(
                      name + (total > 1 ? ' × $total' : ''),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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

  Widget results(double width, bool short, {required bool tiny}) {
    final svo = tool == 3 && issue == Issue.svo;
    final openings = db.prefs['svoStartOnly'] == 'yes';
    final labels =
        width / math.max(1, MediaQuery.textScalerOf(context).scale(14) / 14);
    // Keep the results list mounted while isolating a term. Changing rows
    // on selection would reset the horizontal position of the list.
    final stacked = !tiny && width < 440 && tool != 0;
    final height = short ? buttonSize + 2 : 56.0;
    final close = control(
      Icons.close,
      t('Fechar', 'Close'),
      () => chooseTool(tool),
    );
    final controls = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (parserUnavailable)
            control(
              Icons.warning_amber_outlined,
              t('Revisão básica', 'Basic review'),
              () => menu(
                t('Revisão básica', 'Basic review'),
                [],
                description: t(
                  'O UDPipe não pôde analisar este texto. As regras locais continuam ativas. O agrupamento de flexões está indisponível.',
                  'UDPipe could not analyze this text. Local rules are still active. Grouping by word form is unavailable.',
                ),
              ),
            ),
          resultOptions(width, labels),
          if (svo)
            control(
              Icons.first_page,
              t('Apenas no início da frase', 'Sentence openings only'),
              () {
                prefer('svoStartOnly', openings ? 'no' : 'yes');
                review();
              },
              active: openings,
              label: labels > 690,
            ),
          if (isolated != null)
            control(Icons.layers_outlined, t('Mostrar todas', 'Show all'), () {
              isolated = null;
              paintFindings();
              refresh();
            }, label: labels > 1000),
        ],
      ),
    );
    final matches = checking
        ? Align(
            alignment: Alignment.centerLeft,
            child: SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: p.accent),
            ),
          )
        : findings.isEmpty
        ? Text(
            t('Nenhuma ocorrência.', 'No matches.'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, color: p.soft),
          )
        : Listener(
            onPointerSignal: (event) {
              if (event is PointerScrollEvent &&
                  resultScroll.hasClients &&
                  event.scrollDelta.dy != 0) {
                final pos = resultScroll.position;
                resultScroll.jumpTo(
                  (pos.pixels + event.scrollDelta.dy).clamp(
                    0,
                    pos.maxScrollExtent,
                  ),
                );
              }
            },
            child: ListView.builder(
              controller: resultScroll,
              scrollDirection: Axis.horizontal,
              itemCount: findings.length,
              itemBuilder: (_, i) => chip(findings[i], width),
            ),
          );
    return TextFieldTapRegion(
      child: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: p.border)),
        ),
        padding: EdgeInsets.symmetric(horizontal: width < 555 ? 4 : 14),
        child: stacked
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: buttonSize,
                    child: Row(
                      children: [
                        Expanded(child: controls),
                        close,
                      ],
                    ),
                  ),
                  SizedBox(height: height - 4, child: matches),
                ],
              )
            : SizedBox(
                height: height,
                child: Row(
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: width * (tiny && width < 440 ? .51 : .62),
                      ),
                      child: controls,
                    ),
                    const SizedBox(width: 6),
                    Expanded(child: matches),
                    close,
                  ],
                ),
              ),
      ),
    );
  }
}
