import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:ui' show AppExitResponse, AppExitType;

import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'library/library.dart';
import 'sync/authorization.dart';
import 'sync/cloud.dart';
import 'editor/manuscript.dart';
import 'review/review.dart';

part 'editor/controls.dart';
part 'editor/dialogs.dart';
part 'editor/cloud_icons.dart';
part 'editor/cloud_dialogs.dart';
part 'editor/review_controls.dart';

Future<ReadingStats> _measure(String text, bool pt) async => text.length < 24000
    ? ReadingStats.fromText(text, pt)
    : Isolate.run(() => ReadingStats.fromText(text, pt));

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = Library();
  try {
    await db.load();
    runApp(Folio(db));
  } catch (e) {
    runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: SelectableText(
                  'Fólio\n\nNão foi possível abrir a biblioteca.\nCould not open library.\n\n$e',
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
  final resultScroll = ScrollController();
  final titleFocus = FocusNode(), bodyFocus = FocusNode();
  late TextEditingController title;
  late Manuscript body;
  late UndoHistoryController undo;
  late AppLifecycleListener lifecycle;
  late Set<String> folded;
  Timer? autosave, analysis, metrics;
  int wordCount = 0, tool = -1, serial = 0;
  ReadingStats? reading;
  Issue issue = Issue.cliche;
  LengthFilter lengthFilter = LengthFilter.long;
  Set<WordClass> classes = WordClass.values.toSet();
  String? isolated;
  bool parserUnavailable = false;
  bool bluetoothBusy = false, megaSession = false;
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
  double get buttonSize => touch ? 44 : 36;

  @override
  void initState() {
    super.initState();
    folded = db.books.map((b) => b['id'] as String).toSet();
    attach();
    lifecycle = AppLifecycleListener(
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
    title = TextEditingController(text: row?['title'] ?? '');
    body = Manuscript(row?['body'] ?? '')
      ..showMarkdown = db.prefs['showMarkdown'] != 'no';
    undo = UndoHistoryController();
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
    title.removeListener(changed);
    body.removeListener(changed);
    final oldTitle = title, oldBody = body, oldUndo = undo;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldTitle.dispose();
      oldBody.dispose();
      oldUndo.dispose();
    });
  }

  @override
  void dispose() {
    if (cancelLogin?.isCompleted == false) cancelLogin!.complete();
    lifecycle.dispose();
    resultScroll.dispose();
    autosave?.cancel();
    analysis?.cancel();
    metrics?.cancel();
    title.dispose();
    body.dispose();
    undo.dispose();
    bodyFocus.dispose();
    titleFocus.dispose();
    super.dispose();
  }

  void refresh() {
    if (mounted) setState(() {});
  }

  void message(Object text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text.toString())));
  }

  void prefer(String key, String value) {
    db.prefer(key, value).catchError((Object e) => message(e));
  }

  void changed() {
    final row = db.note;
    if (row['body'] == body.text && row['title'] == title.text) return;
    final newBody = row['body'] != body.text;
    db.change(row, 'body', body.text);
    db.change(row, 'title', title.text);
    schedule();
    if (newBody) {
      measure(delay: true);
      if (tool >= 0) review(delay: true);
    }
  }

  void measure({bool delay = false}) {
    metrics?.cancel();
    final doc = body, text = body.text, pt = db.pt;
    reading = null;
    wordCount = words.allMatches(proseText(text)).length;
    if (wordCount == 0) return;
    metrics = Timer(Duration(milliseconds: delay ? 350 : 0), () async {
      final stats = await _measure(text, pt);
      if (!mounted || body != doc || text != body.text || pt != db.pt) return;
      setState(() => reading = stats);
    });
  }

  void schedule() {
    autosave?.cancel();
    autosave = Timer(const Duration(milliseconds: 450), save);
    refresh();
  }

  Future<bool> save() async {
    autosave?.cancel();
    if (!db.dirty && !saving) {
      await db.save(); // Drain pending preference writes before closing.
      return !db.dirty;
    }
    saving = true;
    try {
      await db.save();
      failed = false;
      return !db.dirty;
    } catch (e) {
      failed = true;
      message(t('Falha ao salvar. ', 'Could not save. ') + e.toString());
      return false;
    } finally {
      saving = false;
      refresh();
    }
  }

  void open(Entry? row, {bool editTitle = false}) {
    analysis?.cancel();
    serial++;
    tool = -1;
    isolated = null;
    findings = [];
    checking = false;
    if (scaffold.currentState?.isDrawerOpen ?? false)
      scaffold.currentState!.closeDrawer();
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
    final seq = ++serial;
    analysis?.cancel();
    findings = [];
    if (!delay) isolated = null;
    parserUnavailable = false;
    checking = tool >= 0;
    body.highlight([], false);
    refresh();
    if (tool < 0) return;
    analysis = Timer(Duration(milliseconds: delay ? 550 : 0), () async {
      try {
        var fallback = false;
        final matches = await analyzeText(
          body.text,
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
      } catch (e) {
        if (seq == serial) message(e);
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
    if (tool == 1) {
      setState(() => isolated = entry.word);
      paintFindings();
    }
    final range = entry.next();
    bodyFocus.requestFocus();
    body.selection = TextSelection(
      baseOffset: range.start,
      extentOffset: range.end,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = bodyFocus.context
          ?.findAncestorStateOfType<EditableTextState>();
      state?.bringIntoView(TextPosition(offset: range.start));
    });
    if (entry.suggestions.isEmpty && entry.note == null) return;
    final doc = body, seq = serial;
    final replacement = await menu(
      entry.label ?? entry.word,
      entry.suggestions.map((w) => (w, Icons.edit_outlined, w)).toList(),
      description: entry.note,
    );
    if (!mounted ||
        body != doc ||
        seq != serial ||
        replacement == null ||
        range.end > body.text.length ||
        range.textInside(body.text) != entry.word)
      return;
    body.value = TextEditingValue(
      text: body.text.replaceRange(range.start, range.end, replacement),
      selection: TextSelection.collapsed(
        offset: range.start + replacement.length,
      ),
    );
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

    bind(LogicalKeyboardKey.keyS, save);
    if (db.books.isNotEmpty) bind(LogicalKeyboardKey.keyO, importFile);
    bind(
      LogicalKeyboardKey.keyN,
      db.books.isEmpty ? newBook : () => newNote(db.book),
      shift: true,
    );
    bind(LogicalKeyboardKey.keyL, toggleLibrary, shift: true);
    if (db.hasNote) {
      bind(LogicalKeyboardKey.keyS, () => export(db.note), shift: true);
      bind(LogicalKeyboardKey.keyF, toggleFocus, shift: true);
      bind(LogicalKeyboardKey.keyB, () => format('**'));
      bind(LogicalKeyboardKey.keyI, () => format('*'));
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
      if (focusMode) {
        toggleFocus();
      } else if (tool >= 0) {
        chooseTool(tool);
      } else if (scaffold.currentState!.isDrawerOpen) {
        toggleLibrary();
      } else {
        FocusScope.of(context).unfocus();
      }
    };
    return keys;
  }

  @override
  Widget build(BuildContext context) {
    final wide = !narrow && !hidden && !focusMode;
    final size = MediaQuery.sizeOf(context);
    final barStyle = p.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: barStyle.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: p.paper,
      ),
      child: PopScope(
        canPop: !busy && !focusMode && tool < 0,
        onPopInvokedWithResult: (popped, _) {
          if (popped || busy) return;
          if (focusMode) {
            toggleFocus();
          } else if (tool >= 0) {
            chooseTool(tool);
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
                  Row(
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
                            final width = space.maxWidth;
                            return Column(
                              children: [
                                if (!tiny || focusMode)
                                  header(width, wide, short),
                                if (!focusMode) toolbar(width),
                                Expanded(
                                  key: const ValueKey('scroll'),
                                  child: page(width, short),
                                ),
                                if (tool >= 0 && !focusMode)
                                  results(width, short),
                                if (!focusMode && !tiny) footer(width, short),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  if (busy) ...[
                    const ModalBarrier(
                      dismissible: false,
                      color: Color(0x66000000),
                    ),
                    Center(
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const CircularProgressIndicator(),
                              const SizedBox(height: 16),
                              Text(t('Sincronizando…', 'Syncing…')),
                              if (cancelLogin != null)
                                TextButton(
                                  onPressed: () {
                                    if (cancelLogin?.isCompleted == false)
                                      cancelLogin!.complete();
                                  },
                                  child: Text(t("Cancelar", "Cancel")),
                                ),
                              if (touch && bluetoothBusy)
                                Text(
                                  t(
                                    'Conecte pelo computador.',
                                    'Connect from your computer.',
                                  ),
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
