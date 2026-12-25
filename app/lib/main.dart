import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:ui' show AppExitResponse, AppExitType;

import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'library/library.dart';
import 'export/publication.dart';
import 'sync/authorization.dart';
import 'sync/cloud.dart';
import 'sync/wire.dart' show PeerWait, SyncCancelled;
import 'editor/manuscript.dart';
import 'review/review.dart';

part 'editor/controls.dart';
part 'editor/find.dart';
part 'editor/writing.dart';
part 'editor/book_tools.dart';
part 'editor/dialogs.dart';
part 'editor/cloud_icons.dart';
part 'editor/cloud_dialogs.dart';
part 'editor/review_controls.dart';

Future<ReadingStats> _measure(String text, bool pt) async =>
    text.length < longNoteThreshold
    ? ReadingStats.fromText(text, pt)
    : Isolate.run(() => ReadingStats.fromText(text, pt));

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = Library();
  try {
    await db.load();
    runApp(Folio(db));
  } catch (error) {
    // A JSON decoding error can include an excerpt of a private chapter.
    // Show the recovery action instead of exposing the exception payload.
    final pt =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'pt';
    final invalid = error is FormatException;
    var retrying = false;
    runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Fólio',
                        style: TextStyle(
                          fontFamily: 'SourceSerif',
                          fontSize: 30,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        pt
                            ? 'Não foi possível abrir a biblioteca.'
                            : 'Could not open the library.',
                        style: const TextStyle(fontSize: 18),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        invalid
                            ? (pt
                                  ? 'A biblioteca está em um formato inválido. Preserve o arquivo original e verifique sua cópia de segurança.'
                                  : 'Invalid library format. Keep the original file and check your backup.')
                            : (pt
                                  ? 'Verifique o espaço livre e as permissões de acesso aos arquivos.'
                                  : 'Check free storage space and file permissions.'),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      StatefulBuilder(
                        builder: (context, update) => FilledButton.icon(
                          icon: const Icon(Icons.refresh),
                          label: Text(pt ? 'Tentar novamente' : 'Retry'),
                          onPressed: retrying
                              ? null
                              : () {
                                  update(() => retrying = true);
                                  main();
                                },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class Palette {
  final bool dark;
  final Color paper, side, ink, soft, border, accent, active;
  Palette(String theme)
    : dark = theme != 'light',
      paper = Color(switch (theme) {
        'dark' => 0xff1c1e1e,
        'oled' => 0xff000000,
        _ => 0xfffffefa,
      }),
      side = Color(switch (theme) {
        'dark' => 0xff171919,
        'oled' => 0xff000000,
        _ => 0xfff5f5ee,
      }),
      ink = Color(theme == 'light' ? 0xff292e28 : 0xffe5e6e3),
      soft = Color(theme == 'light' ? 0xff626b62 : 0xffb6bcb8),
      border = Color(theme == 'light' ? 0xffe6e6dd : 0xff343735),
      accent = Color(theme == 'light' ? 0xff285d49 : 0xffa3d8bf),
      active = Color(theme == 'light' ? 0xffe0eae0 : 0xff1b352a);
}

class Folio extends StatefulWidget {
  const Folio(this.db, {super.key});
  final Library db;
  @override
  State<Folio> createState() => _FolioState();
}

class _FolioState extends State<Folio> {
  @override
  Widget build(BuildContext context) {
    final db = widget.db, p = Palette(db.theme);
    final scheme =
        ColorScheme.fromSeed(
          seedColor: p.accent,
          brightness: p.dark ? Brightness.dark : Brightness.light,
        ).copyWith(
          primary: p.accent,
          onPrimary: p.paper,
          surface: p.paper,
          onSurface: p.ink,
          outlineVariant: p.border,
        );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Fólio',
      locale: db.pt ? const Locale('pt', 'BR') : const Locale('en', 'US'),
      supportedLocales: const [Locale('pt', 'BR'), Locale('en', 'US')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        fontFamily: 'SourceSans',
        colorScheme: scheme,
        scaffoldBackgroundColor: p.paper,
        dividerColor: p.border,
        hoverColor: p.active,
        iconTheme: IconThemeData(color: p.soft, size: 19),
        splashFactory: NoSplash.splashFactory,
        textSelectionTheme: TextSelectionThemeData(
          cursorColor: p.accent,
          selectionColor: p.accent.withValues(alpha: .24),
        ),
      ),
      home: Desk(db, p, () => setState(() {})),
    );
  }
}

class Desk extends StatefulWidget {
  const Desk(this.db, this.colors, this.retheme, {super.key});
  final Library db;
  final Palette colors;
  final VoidCallback retheme;
  @override
  State<Desk> createState() => _DeskState();
}

class _DeskState extends State<Desk> {
  Library get db => widget.db;
  Palette get p => widget.colors;
  String t(String pt, String en) => db.t(pt, en);
  final scaffold = GlobalKey<ScaffoldState>();
  final resultScroll = ScrollController(keepScrollOffset: false);
  final titleFocus = FocusNode(), bodyFocus = FocusNode();
  late TextEditingController title;
  late Manuscript body;
  Map<String, _Edit>? bulkUndo, bulkRedo;
  Entry? _attached;
  String? get attachedId => _attached?['id'];
  late ScrollController pageScroll;
  Timer? positionTimer;
  bool _mirrorNotified = false;
  late AppLifecycleListener lifecycle;
  late Set<String> folded;
  Timer? autosave, analysis, metrics;
  String bookReviewKey = '';
  final bookReviews = <String, _ChapterReview>{};
  int tool = -1, serial = 0;
  final counters = ValueNotifier<(int, ReadingStats?)>((0, null));
  int get wordCount => counters.value.$1;
  ReadingStats? get reading => counters.value.$2;
  Issue issue = Issue.cliche;
  LengthFilter lengthFilter = LengthFilter.long;
  Set<WordClass> classes = WordClass.values.toSet();
  String? isolated;
  bool parserUnavailable = false;
  Timer? syncTimer;
  bool autoRunning = false, choosingSync = false;
  int syncRetries = 0;
  String? syncNotice;
  bool bluetoothBusy = false, megaSession = false;
  PeerWait? peerWait;
  final grants = GrantStore();
  Completer<void>? cancelLogin;
  List<Finding> findings = [];
  bool hidden = false,
      focusMode = false,
      busy = false,
      saving = false,
      checking = false,
      failed = false;
  bool get narrow => MediaQuery.sizeOf(context).width < 815;
  bool get touch => Theme.of(context).platform == TargetPlatform.android;
  double get buttonSize => touch ? 48 : 36;

  @override
  void initState() {
    super.initState();
    folded = db.books.map((b) => b['id'] as String).toSet();
    attach();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (db.invalidPreferences) {
        message(
          t(
            'Não foi possível ler as configurações. O Fólio abriu seus textos com as opções padrão.',
            'Settings could not be read. Folio opened your writing with default settings.',
          ),
        );
      }
      checkMirror();
      planSync();
    });
    lifecycle = AppLifecycleListener(
      onResume: () => planSync(),
      onInactive: () => save(),
      onPause: () => save(),
      onExitRequested: () async {
        if (busy) return AppExitResponse.cancel;
        return await save() ? AppExitResponse.exit : AppExitResponse.cancel;
      },
    );
  }

  void attach() {
    final row = db.current;
    _attached = row;
    title = TextEditingController(text: row?['title'] ?? '');
    body = Manuscript(row?['body'] ?? '');
    final offset = restorePosition(row);
    pageScroll = ScrollController(keepScrollOffset: false)
      ..addListener(positionChanged);
    final scroll = pageScroll;
    if (offset > 0)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || pageScroll != scroll || !scroll.hasClients) return;
        scroll.jumpTo(math.min(offset, scroll.position.maxScrollExtent));
      });
    configureText();
    body.showMarkdown = db.prefs['showMarkdown'] != 'no';
    measure();
    if (row == null) {
      focusMode = false;
      return;
    }
    folded.remove(row['book']);
    title.addListener(changed);
    body.addListener(changed);
  }

  void detach() {
    savePosition();
    final oldScroll = pageScroll..removeListener(positionChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldScroll.dispose();
    });
    title.removeListener(changed);
    body.removeListener(changed);
    final oldTitle = title, oldBody = body;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldTitle.dispose();
      oldBody.dispose();
    });
  }

  @override
  void dispose() {
    if (cancelLogin?.isCompleted == false) cancelLogin!.complete();
    peerWait?.cancel();
    syncTimer?.cancel();
    lifecycle.dispose();
    counters.dispose();
    resultScroll.dispose();
    positionTimer?.cancel();
    pageScroll.dispose();
    autosave?.cancel();
    analysis?.cancel();
    metrics?.cancel();
    title.dispose();
    body.dispose();
    bodyFocus.dispose();
    titleFocus.dispose();
    super.dispose();
  }

  void refresh() {
    if (mounted) setState(() {});
  }

  // Exceptions from JSON decoding, file pickers and platform channels can
  // include manuscript text, document URIs or local paths. Only display
  // messages that were written for the reader.
  void message(String text, {VoidCallback? retry}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          action: retry == null
              ? null
              : SnackBarAction(
                  label: t('Tentar novamente', 'Retry'),
                  onPressed: retry,
                ),
        ),
      );
  }

  void checkMirror() {
    if (!mounted) return;
    if (db.mirrorPending && !_mirrorNotified) {
      message(
        t(
          'Biblioteca salva. A pasta Markdown pode conter cópias antigas. Verifique o espaço e as permissões e reabra o Fólio.',
          'Library saved. The Markdown folder may contain old copies. Check free space and permissions, then reopen Folio.',
        ),
      );
    }
    _mirrorNotified = db.mirrorPending;
  }

  void prefer(String key, String value) {
    db.prefer(key, value).catchError((Object _) {
      if (db.prefs[key] != value) return;
      message(
        t(
          'A configuração vale só para esta sessão. Verifique o espaço e as permissões.',
          'This setting applies only to this session. Check free space and permissions.',
        ),
        retry: () {
          if (db.prefs[key] == value) prefer(key, value);
        },
      );
    });
  }

  String storageError(Object error) {
    if (error is StateError) {
      return t(
        'A biblioteca mudou em outra janela. Exporte as alterações antes de reabrir o Fólio.',
        'Another window changed the library. Export your edits before reopening Folio.',
      );
    }
    if (error is FormatException) {
      return error.message == '16 MiB'
          ? t(
              'A biblioteca ultrapassou 16 MiB. Exporte o texto antes de reduzi-lo.',
              'The library exceeds 16 MiB. Export your writing before shortening it.',
            )
          : t(
              'Dados inválidos. Exporte suas alterações e confira a cópia de segurança.',
              'Invalid data. Export your changes and check your backup.',
            );
    }
    return t(
      'Verifique o espaço livre e as permissões de acesso aos arquivos.',
      'Check free storage space and file permissions.',
    );
  }

  void changed() {
    if (!db.hasNote || db.selected != attachedId) return;
    final row = db.note;
    final newBody = row['body'] != body.markdown;
    final newTitle = row['title'] != title.text;
    if (!newBody && !newTitle) {
      positionChanged();
      return;
    }
    if (newBody) bulkUndo = bulkRedo = null;
    final refreshDesk = !db.dirty || newTitle;
    db.change(row, 'body', body.markdown);
    db.change(row, 'title', title.text);
    if (db.prefs['note'] != db.selected) prefer('note', db.selected);
    // The text field listens to its own controller. While typing a body,
    // only the first dirty edit needs to refresh the surrounding controls.
    schedule(refreshDesk: refreshDesk);
    if (newBody) {
      centerCaret();
      measure(delay: true);
      if (tool >= 0) review(delay: true);
    }
  }

  void measure({bool delay = false}) {
    metrics?.cancel();
    final doc = body, text = body.markdown, pt = db.reviewPt;
    if (text.length < longNoteThreshold) {
      counters.value = (words.allMatches(proseText(text)).length, null);
      if (wordCount == 0) return;
    } else {
      // A new document must not briefly show the previous book's count.
      counters.value = (delay ? wordCount : 0, null);
    }
    metrics = Timer(Duration(milliseconds: delay ? 350 : 0), () async {
      final stats = await _measure(text, pt);
      if (!mounted || body != doc || text != body.markdown || pt != db.reviewPt)
        return;
      counters.value = (stats.wordCount, stats);
    });
  }

  void schedule({bool refreshDesk = true}) {
    autosave?.cancel();
    if (db.dirty) planSync();
    autosave = Timer(const Duration(milliseconds: 450), save);
    if (refreshDesk) refresh();
  }

  Future<bool> save() async {
    autosave?.cancel();
    savePosition();
    saving = true;
    try {
      await db.save(); // Also drain queued preference writes before closing.
      if (failed && mounted)
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
      failed = false;
      checkMirror();
      return !db.dirty;
    } catch (e) {
      failed = true;
      message(
        t('Falha ao salvar. ', 'Could not save. ') + storageError(e),
        retry: save,
      );
      return false;
    } finally {
      saving = false;
      refresh();
    }
  }

  void open(Entry? row, {bool editTitle = false}) {
    if (scaffold.currentState?.isDrawerOpen ?? false)
      scaffold.currentState!.closeDrawer();
    // Tapping the current note, archiving a different book or syncing an
    // unchanged manuscript should not discard undo, selection or scroll.
    if (!editTitle &&
        row != null &&
        row['id'] == attachedId &&
        row['title'] == title.text &&
        row['body'] == body.markdown) {
      db.selected = attachedId!;
      final parentChanged = row != _attached;
      _attached = row;
      if (parentChanged) {
        measure();
        if (tool >= 0) review();
      }
      schedule();
      return;
    }
    analysis?.cancel();
    serial++;
    tool = -1;
    isolated = null;
    findings = [];
    checking = false;
    bulkUndo = bulkRedo = null;
    detach();
    FocusScope.of(context).unfocus();
    db.selected = row?['id'] ?? '';
    attach();
    prefer('note', db.selected);
    schedule();
    if (editTitle)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) titleFocus.requestFocus();
      });
  }

  void newNote(Entry book) => open(db.add('', book['id'], ''), editTitle: true);
  void toggleLibrary() {
    if (narrow) {
      if (scaffold.currentState!.isDrawerOpen) {
        scaffold.currentState!.closeDrawer();
      } else {
        FocusScope.of(context).unfocus();
        scaffold.currentState!.openDrawer();
      }
    } else {
      setState(() {
        if (focusMode) {
          focusMode = false;
          hidden = false;
        } else {
          hidden = !hidden;
        }
      });
    }
  }

  void toggleFocus() {
    setState(() => focusMode = !focusMode);
    bodyFocus.requestFocus();
  }

  void review({bool delay = false}) {
    final alreadyWaiting = delay && checking;
    final seq = ++serial;
    analysis?.cancel();
    findings = [];
    if (!delay) {
      isolated = null;
      if (resultScroll.hasClients) resultScroll.jumpTo(0);
    }
    parserUnavailable = false;
    checking = tool >= 0;
    body.highlight([], false);
    if (!alreadyWaiting) refresh();
    if (tool < 0) return;
    analysis = Timer(Duration(milliseconds: delay ? 550 : 0), () async {
      try {
        var fallback = false;
        final matches = await analyzeText(
          body.markdown,
          tool,
          tool == 3
              ? issue.index
              : tool == 4
              ? lengthFilter.index
              : 0,
          db,
          classes: classes,
          isCurrent: () => mounted && seq == serial,
          onParserError: () => fallback = true,
        );
        if (!mounted || seq != serial) return;
        parserUnavailable = fallback;
        findings = matches;
        if (!matches.any((f) => f.word == isolated)) isolated = null;
        paintFindings();
      } catch (_) {
        if (seq == serial) {
          message(
            t(
              'A revisão foi interrompida. Abra a ferramenta de novo.',
              'Review stopped. Reopen the tool to try again.',
            ),
          );
        }
      } finally {
        if (seq == serial) {
          checking = false;
          refresh();
        }
      }
    });
  }

  void paintFindings() {
    body.highlight(
      isolated == null
          ? findings
          : findings.where((f) => f.word == isolated).toList(),
      tool == 0,
    );
  }

  void chooseTool(int index) {
    tool = tool == index ? -1 : index;
    review();
  }

  void format(String left, {bool line = false, String? right}) {
    if (body.value.composing.isValid) body.clearComposing();
    if (line) {
      body.prefix(left);
    } else {
      body.surround(left, right);
    }
    bodyFocus.requestFocus();
  }

  Future<void> reveal(Finding entry) async {
    if (!findings.contains(entry)) return;
    final doc = body, seq = serial;
    if (tool == 1 || tool == 3) {
      setState(() => isolated = entry.word);
      paintFindings();
    }
    final sourceRange = entry.next();
    final range = body.visibleRange(sourceRange);
    // Reviewing on a phone should not summon the keyboard and cover the
    // passage. If it was already open, keep the active text connection.
    if (!touch) bodyFocus.requestFocus();
    body.selection = TextSelection(
      baseOffset: range.start,
      extentOffset: range.end,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          body != doc ||
          seq != serial ||
          range.end > doc.text.length)
        return;
      final state = bodyFocus.context
          ?.findAncestorStateOfType<EditableTextState>();
      state?.bringIntoView(TextPosition(offset: range.start));
    });
    // Repeated clicks should jump straight to the next match. Only the
    // usage comparison in Potential Issues needs its own explanation panel.
    if (tool == 3 && issue != Issue.misused) return;
    if (entry.suggestions.isEmpty && entry.note == null) return;
    final replacement = await menu(
      entry.label ?? entry.word,
      entry.suggestions.map((w) => (w, Icons.edit_outlined, w)).toList(),
      description: entry.note,
    );
    if (!mounted ||
        body != doc ||
        seq != serial ||
        replacement == null ||
        sourceRange.end > body.markdown.length ||
        sourceRange.textInside(body.markdown) != entry.word)
      return;
    body.correct(sourceRange, replacement);
  }

  Map<ShortcutActivator, VoidCallback> shortcuts() {
    final keys = <ShortcutActivator, VoidCallback>{};
    void bind(
      LogicalKeyboardKey key,
      VoidCallback callback, {
      bool shift = false,
    }) {
      keys[SingleActivator(key, control: true, shift: shift)] = callback;
    }

    bind(LogicalKeyboardKey.keyP, quickOpen);
    bind(LogicalKeyboardKey.keyS, save);
    bind(LogicalKeyboardKey.comma, settings);
    if (db.books.isNotEmpty) bind(LogicalKeyboardKey.keyO, importFile);
    bind(
      LogicalKeyboardKey.keyN,
      db.books.isEmpty ? newBook : () => newNote(db.book),
      shift: true,
    );
    bind(LogicalKeyboardKey.keyL, toggleLibrary, shift: true);
    if (db.hasNote) {
      bind(LogicalKeyboardKey.keyS, () => export(db.note), shift: true);
      bind(LogicalKeyboardKey.keyF, findText);
      bind(LogicalKeyboardKey.keyF, toggleFocus, shift: true);
      bind(LogicalKeyboardKey.keyB, () {
        if (!titleFocus.hasFocus) format('**');
      });
      bind(LogicalKeyboardKey.keyI, () {
        if (!titleFocus.hasFocus) format('*');
      });
      bind(LogicalKeyboardKey.keyK, () {
        if (!titleFocus.hasFocus) insertLink();
      });
    }
    if (Platform.isLinux) {
      for (final key in [LogicalKeyboardKey.keyQ, LogicalKeyboardKey.keyW]) {
        bind(key, () async {
          if (!busy && await save())
            await ServicesBinding.instance.exitApplication(
              AppExitType.cancelable,
            );
        });
      }
    }
    keys[const SingleActivator(LogicalKeyboardKey.escape)] = () {
      if (scaffold.currentState!.isDrawerOpen) {
        scaffold.currentState!.closeDrawer();
      } else if (focusMode) {
        toggleFocus();
      } else if (tool >= 0) {
        chooseTool(tool);
      } else {
        FocusScope.of(context).unfocus();
      }
    };
    return keys;
  }

  @override
  Widget build(BuildContext context) {
    final wide = !narrow && !hidden && !focusMode;
    configureText();
    final size = MediaQuery.sizeOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final barStyle = p.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: barStyle.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: p.paper,
      ),
      child: PopScope(
        canPop:
            !busy && !focusMode && tool < 0 && !db.dirty && !saving && !failed,
        onPopInvokedWithResult: (popped, _) async {
          if (popped) return;
          if (busy) {
            peerWait?.cancel();
            if (cancelLogin?.isCompleted == false) cancelLogin!.complete();
            return;
          }
          if (scaffold.currentState?.isDrawerOpen ?? false) {
            scaffold.currentState!.closeDrawer();
          } else if (focusMode) {
            toggleFocus();
          } else if (tool >= 0) {
            chooseTool(tool);
          } else if (Platform.isAndroid &&
              await save() &&
              context.mounted &&
              !busy &&
              ModalRoute.of(context)?.isCurrent == true) {
            await SystemNavigator.pop();
          }
        },
        child: CallbackShortcuts(
          bindings: busy ? {} : shortcuts(),
          child: Scaffold(
            key: scaffold,
            drawer: narrow
                ? Drawer(
                    width: math.min(315, size.width * .91),
                    shape: const RoundedRectangleBorder(),
                    child: SafeArea(child: library()),
                  )
                : null,
            body: SafeArea(
              child: Stack(
                children: [
                  ExcludeFocus(
                    excluding: busy,
                    child: Row(
                      children: [
                        if (wide)
                          SizedBox(
                            width: (size.width * .215).clamp(257, 305),
                            child: library(),
                          ),
                        Expanded(
                          key: const ValueKey('page'),
                          child: LayoutBuilder(
                            builder: (_, space) {
                              if (!db.hasNote) return emptyPage(wide);
                              final short = space.maxHeight < 465;
                              final tiny = space.maxHeight < 310;
                              final cramped = space.maxHeight < 215;
                              final editing = short && keyboard;
                              final canShowControls = space.maxHeight >= 100;
                              final width = space.maxWidth;
                              return Column(
                                children: [
                                  if (focusMode
                                      ? canShowControls
                                      : !tiny && !editing)
                                    header(width, wide, short),
                                  if (!focusMode &&
                                      canShowControls &&
                                      (!cramped || tool < 0))
                                    toolbar(width),
                                  Expanded(
                                    key: const ValueKey('scroll'),
                                    child: page(width, short),
                                  ),
                                  if (tool >= 0 &&
                                      !focusMode &&
                                      canShowControls)
                                    results(
                                      width,
                                      short,
                                      tiny: tiny || editing,
                                    ),
                                  if (!focusMode && !tiny)
                                    ListenableBuilder(
                                      listenable: counters,
                                      builder: (_, _) => footer(width, short),
                                    ),
                                ],
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (busy) ...[
                    const ModalBarrier(
                      dismissible: false,
                      color: Color(0x66000000),
                    ),
                    Center(
                      child: Card(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const CircularProgressIndicator(),
                              const SizedBox(height: 16),
                              Text(
                                peerWait?.waiting == true
                                    ? t(
                                        'Aguardando o computador…',
                                        'Waiting for the computer…',
                                      )
                                    : bluetoothBusy
                                    ? t(
                                        'Sincronizando por Bluetooth…',
                                        'Syncing over Bluetooth…',
                                      )
                                    : t('Sincronizando…', 'Syncing…'),
                                textAlign: TextAlign.center,
                              ),
                              if (peerWait?.waiting == true)
                                Text(
                                  t(
                                    'Conecte pelo outro aparelho.',
                                    'Connect from the other device.',
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              if (cancelLogin != null ||
                                  peerWait?.waiting == true)
                                TextButton(
                                  onPressed: () {
                                    peerWait?.cancel();
                                    if (cancelLogin?.isCompleted == false)
                                      cancelLogin!.complete();
                                  },
                                  child: Text(t("Cancelar", "Cancel")),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
