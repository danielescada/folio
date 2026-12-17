import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:flutter/services.dart' show rootBundle, TextRange;

/// A syntactic word. Several words may have the same range (e.g. de + a = da).
/// Both offsets refer to the original Dart string, including its Markdown.
class UdWord {
  final TextRange range;
  final int id, head;
  final String pos, relation, features, lemma, form;
  const UdWord(
    this.range,
    this.id,
    this.head,
    this.pos,
    this.relation,
    this.features,
    this.lemma,
    this.form,
  );
  String get key => form.toLowerCase().replaceAll('’', "'");
  bool get nominal => pos == 'NOUN' || pos == 'PROPN';
  bool get verbal => pos == 'VERB' || pos == 'AUX';
  bool get subject => relation == 'nsubj' || relation == 'nsubj:pass';
  bool get plural => features.contains('Number=Plur');
  bool get singular => features.contains('Number=Sing');
}

typedef UdSentence = List<UdWord>;
typedef UdDocument = List<UdSentence>;

// The indices also define the levels in folio_udpipe.cpp.
enum UdLevel { boundaries, tags, dependencies }

String get _libraryPath {
  const testLibrary = String.fromEnvironment('FOLIO_UDPIPE_LIB');
  if (testLibrary.isNotEmpty) return testLibrary;
  if (Platform.isAndroid) return 'libfolio_udpipe.so';
  return File(Platform.resolvedExecutable).parent.path +
      '/lib/libfolio_udpipe.so';
}

class _Native {
  final DynamicLibrary lib = DynamicLibrary.open(_libraryPath);
  late final _load = lib
      .lookupFunction<
        Pointer<Void> Function(Pointer<Uint8>, Size),
        Pointer<Void> Function(Pointer<Uint8>, int)
      >('folio_ud_load');
  late final _free = lib
      .lookupFunction<
        Void Function(Pointer<Void>),
        void Function(Pointer<Void>)
      >('folio_ud_free');
  late final _analyze = lib
      .lookupFunction<
        Pointer<Utf8> Function(Pointer<Void>, Pointer<Utf8>, Int32),
        Pointer<Utf8> Function(Pointer<Void>, Pointer<Utf8>, int)
      >('folio_ud_analyze_level');
  Pointer<Void> handle = nullptr;

  void load(Uint8List bytes) {
    final data = malloc<Uint8>(bytes.length);
    try {
      data.asTypedList(bytes.length).setAll(0, bytes);
      handle = _load(data, bytes.length);
      if (handle == nullptr) throw const FormatException('UDPipe model');
    } finally {
      malloc.free(data);
    }
  }

  void close() {
    if (handle != nullptr) _free(handle);
    handle = nullptr;
  }

  String process(String text, UdLevel level) {
    final data = text.toNativeUtf8();
    try {
      final output = _analyze(handle, data, level.index);
      if (output == nullptr) throw const FormatException('UDPipe analysis');
      return output.toDartString();
    } finally {
      malloc.free(data);
    }
  }
}

// Keep Markdown markers and link targets out of the model without moving the
// user's cursor. UTF-16 offsets are computed against this length-preserving mask.
final _markup = RegExp(
  r"\uFFFC+|\]\([^)\n]*\)|[*_~\x60#>\[\]\x00]|\p{So}",
  unicode: true,
);
final _paragraph = RegExp(r'\r?\n[ \t]*\r?\n');
String _mask(String s) =>
    s.replaceAllMapped(_markup, (m) => ' ' * (m.end - m.start));

void _decode(String source, int offset, String output, UdDocument document) {
  final positions = Uint32List(source.length + 1);
  var count = 0, unit = offset;
  for (final rune in source.runes) {
    positions[count++] = unit;
    unit += rune > 0xffff ? 2 : 1;
  }
  positions[count] = unit;
  var line = <UdWord>[];
  for (final row in output.split('\n')) {
    if (row.isEmpty) {
      if (line.isNotEmpty) document.add(line);
      line = [];
      continue;
    }
    final fields = row.split('\t');
    if (fields.length != 8) throw const FormatException('UDPipe row');
    final start = int.parse(fields[0]), end = int.parse(fields[1]);
    if (start < 0 || end <= start || end > count)
      throw const FormatException('UDPipe range');
    line.add(
      UdWord(
        TextRange(start: positions[start], end: positions[end]),
        line.length + 1,
        int.parse(fields[2]),
        fields[3],
        fields[4],
        fields[5],
        fields[6],
        fields[7],
      ),
    );
  }
}

// Only retain unchanged paragraphs from the last document, with a bounded
// cache. Never send the manuscript to another process or store a copy on disk.
class _Parser {
  final native = _Native();
  Map<String, (UdLevel, String)> cache = {};
  Future<UdDocument> process(
    String text,
    UdLevel level,
    SendPort? owner,
  ) async {
    final document = <UdSentence>[];
    final next = <String, (UdLevel, String)>{};
    var size = 0;
    void paragraph(int start, int end) {
      final masked = _mask(text.substring(start, end));
      if (masked.trim().isEmpty) return;
      final saved = next[masked] ?? cache[masked];
      final entry = saved != null && saved.$1.index >= level.index
          ? saved
          : (level, native.process(masked, level));
      final output = entry.$2;
      if (!next.containsKey(masked) &&
          size + output.length + masked.length <= 2000000) {
        next[masked] = entry;
        size += output.length + masked.length;
      }
      _decode(masked, start, output, document);
    }

    var start = 0;
    final clock = Stopwatch()..start();
    for (final gap in _paragraph.allMatches(text)) {
      paragraph(start, gap.start);
      start = gap.end;
      // A newer keystroke can make the rest of a long chapter obsolete.
      // Cooperate between paragraphs without interrupting a native call.
      if (owner != null && clock.elapsedMilliseconds >= 75) {
        final progress = ReceivePort();
        try {
          owner.send((check: progress.sendPort));
          final keepGoing = await progress.first.timeout(
            const Duration(seconds: 30),
            onTimeout: () => false,
          );
          if (keepGoing != true) {
            cache = next;
            return [];
          }
        } finally {
          progress.close();
        }
        clock.reset();
      }
    }
    paragraph(start, text.length);
    cache = next;
    return document;
  }

  void close() {
    native.close();
    cache.clear();
  }
}

// Serialize requests in one isolate. Only the selected language is resident.
// Ask the root isolate for the asset on demand, never for each keystroke.
void _serve(SendPort ready) async {
  final commands = ReceivePort();
  ready.send(commands.sendPort);
  _Parser? parser;
  bool? language;
  Timer? idle;
  void dispose() {
    parser?.close();
    parser = null;
    language = null;
  }

  await for (final command in commands) {
    final (reply, text, pt, level, cancellable) =
        command as (SendPort, String, bool, UdLevel, bool);
    idle?.cancel();
    try {
      if (language != pt) {
        dispose();
        parser = _Parser();
        final asset = ReceivePort();
        try {
          reply.send(asset.sendPort);
          final bytes = await asset.first;
          if (bytes is! TransferableTypedData)
            throw const FormatException('UDPipe asset');
          parser!.native.load(bytes.materialize().asUint8List());
          language = pt;
        } finally {
          asset.close();
        }
      }
      reply.send(
        await parser!.process(text, level, cancellable ? reply : null),
      );
      idle = Timer(const Duration(minutes: 3), dispose);
    } catch (e) {
      dispose();
      reply.send(e.runtimeType.toString());
    }
  }
}

Future<SendPort> _start() async {
  final ready = ReceivePort();
  try {
    await Isolate.spawn(_serve, ready.sendPort, debugName: 'Fólio UDPipe');
    return await ready.first as SendPort;
  } finally {
    ready.close();
  }
}

final _worker = _start();
Future<void>? _available;

/// The simple Dart rules are still available on development builds without
/// a native library. Production callers can surface a localized warning.
Future<UdDocument> parseWithUdpipe(
  String text,
  bool pt, {
  UdLevel level = UdLevel.dependencies,
  bool Function()? isCurrent,
}) async {
  if (text.trim().isEmpty) return [];
  if (Platform.isLinux && !File(_libraryPath).existsSync())
    throw StateError('UDPipe library');
  // Check queued edits before sending the entire chapter to the worker.
  final previous = _available;
  final done = Completer<void>();
  _available = done.future;
  if (previous != null) await previous;
  try {
    if (isCurrent?.call() == false) return [];
    final parsed = await _request(text, pt, level, isCurrent);
    return isCurrent?.call() == false ? [] : parsed;
  } finally {
    // Do not keep a completed request (and its originating async zone)
    // alive when the queue has drained.
    if (_available == done.future) _available = null;
    done.complete();
  }
}

Future<UdDocument> _request(
  String text,
  bool pt,
  UdLevel level,
  bool Function()? isCurrent,
) async {
  final worker = await _worker;
  final reply = ReceivePort();
  try {
    worker.send((reply.sendPort, text, pt, level, isCurrent != null));
    await for (final message in reply) {
      if (message is ({SendPort check})) {
        message.check.send(isCurrent?.call() != false);
      } else if (message is SendPort) {
        try {
          final name = pt ? 'portuguese' : 'english';
          final asset = await rootBundle.load('assets/udpipe/$name.udpipe');
          message.send(TransferableTypedData.fromList([asset]));
        } catch (_) {
          message.send(null);
          rethrow;
        }
      } else if (message is UdDocument) {
        return message;
      } else {
        throw StateError('UDPipe $message');
      }
    }
    throw StateError('UDPipe worker');
  } finally {
    reply.close();
  }
}
