import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writer/library/records.dart';
import 'package:writer/sync/wire.dart';
import 'package:writer/sync/linux_bluetooth.dart';

class BufferLink implements Link {
  BufferLink(this.data);
  final List<int> data;
  int position = 0;
  final sent = <int>[];
  @override
  Future<void> close() async {}
  @override
  Future<Uint8List> read(int maximum) async {
    final end = min<int>(data.length, position + min<int>(3, maximum));
    final chunk = data.sublist(position, end);
    position = end;
    return Uint8List.fromList(chunk);
  }

  @override
  Future<void> write(Uint8List bytes) async {
    sent.addAll(bytes);
  }
}

const book = <String, dynamic>{
  'id': 'b',
  'book': 'root',
  'title': 'Histórias',
  'body': '',
  'rev': 'r',
  'past': [],
};
const tablet = <String, dynamic>{
  'id': 'n',
  'book': 'b',
  'title': 'Cena',
  'body': 'No tablet…',
  'rev': 'a',
  'past': ['x'],
};
final desktop = <String, dynamic>{
  ...tablet,
  'body': 'No computador.',
  'rev': 'b',
};

Uint8List unhex(String s) => Uint8List.fromList([
  for (int i = 0; i < s.length; i += 2)
    int.parse(s.substring(i, i + 2), radix: 16),
]);

(int, int) socketPair() => using((arena) {
  final pair = arena<Int32>(2);
  final open = DynamicLibrary.process()
      .lookupFunction<
        Int32 Function(Int32, Int32, Int32, Pointer<Int32>),
        int Function(int, int, int, Pointer<Int32>)
      >('socketpair');
  if (open(1, 1 | 0x800, 0, pair) != 0)
    throw const SocketException('socketpair');
  return (pair[0], pair[1]);
});

Future<List<Entry>> desktopPeer(int fd, bool android) async {
  final link = LinuxLink(fd, timeout: 6);
  try {
    return await desktopExchange(
      link,
      [book, desktop],
      listen: !android,
      android: android,
    );
  } finally {
    await link.close();
  }
}

Future<List<Entry>> otherPeer(int fd, bool android) async {
  final link = LinuxLink(fd, timeout: 6);
  final rows = [
    book,
    tablet,
    {...tablet, 'id': 'long', 'rev': 'c', 'body': 'ação 🍃 ' * 16000},
  ];
  try {
    if (!android)
      return await desktopExchange(link, rows, listen: false, android: false);
    final result = await androidExchange(
      link,
      rows,
      (values) async => {'items': values},
    );
    return result['items'];
  } finally {
    await link.close();
  }
}

void main() {
  test('Cancel is effective only until a peer has connected', () async {
    var connected = 0;
    final pending = PeerWait(() => connected++);
    pending.cancel();
    pending.cancel();
    await pending.cancelled;
    expect(pending.connected, throwsA(isA<SyncCancelled>()));
    expect(connected, 0);
    final active = PeerWait(() => connected++);
    active.connected();
    active.cancel();
    expect(active.waiting, isFalse);
    expect(active.check, returnsNormally);
    expect(connected, 1);
  });
  test(
    'A peer cannot replace text using the same revision or move a note',
    () async {
      for (final item in [
        {...tablet, 'body': 'Unrelated data'},
        {...tablet, 'book': 'root'},
      ]) {
        final outgoing = BufferLink([]);
        await sendLibrary(outgoing, [book, item]);
        final response = BufferLink(outgoing.sent);
        await expectLater(
          androidExchange(response, [
            book,
            tablet,
          ], (_) async => fail('commit')),
          throwsFormatException,
        );
      }
    },
  );
  test('Legacy FOL1 bytes, fragmented reads and Unicode', () async {
    const previous =
        '[{"id": "b", "book": "root", "rev": "r", "past": [], "title": "Histórias", "body": ""}]';
    final payload = utf8.encode(previous);
    final link = BufferLink([
      ...ascii.encode('FOL1'),
      0,
      0,
      0,
      payload.length,
      ...payload,
    ]);
    expect(await receiveLibrary(link), [book]);
    await sendLibrary(link, [book, tablet]);
    expect(ascii.decode(link.sent.sublist(0, 4)), 'FOL1');
    expect(
      ByteData.sublistView(Uint8List.fromList(link.sent), 4).getUint32(0),
      link.sent.length - 8,
    );
    expect(jsonDecode(utf8.decode(link.sent.sublist(8))), [book, tablet]);
  });
  test('Reject truncated, wrong magic and oversized transfers', () async {
    for (final frame in [
      '464f4c31000000035b5d',
      '454f4c31000000025b5d',
      '464f4c3101000001',
    ]) {
      await expectLater(
        receiveLibrary(BufferLink(unhex(frame))),
        throwsFormatException,
      );
    }
  });
  test(
    'Android rejects missing notes and only acknowledges after commit',
    () async {
      final link = BufferLink([]);
      await sendLibrary(link, [book]);
      final bad = BufferLink(link.sent);
      await expectLater(
        androidExchange(bad, [book, tablet], (_) async => fail('data loss')),
        throwsFormatException,
      );
      expect(
        bad.sent.sublist(bad.sent.length - 4),
        isNot(ascii.encode('OKAY')),
      );
      final ok = BufferLink(link.sent);
      await androidExchange(ok, [book], (rows) async {
        expect(ok.sent, link.sent);
        return {'items': rows};
      });
      expect(ok.sent, [...link.sent, ...ascii.encode('OKAY')]);
    },
  );
  test('Android UUID and BlueZ address layout, SDP channel response', () {
    final query = discoveryQuery();
    expect(query.length, 32);
    expect(query.sublist(8, 24), unhex('ae7867d354294cb68312354c5f5ddcb5'));
    expect(
      channelFromReply(
        unhex('0700010018001535133511090004350c35031901003505190003080c00'),
      ),
      12,
    );
    expect(
      () => channelFromReply(unhex('07000100050002350000')),
      throwsFormatException,
    );
    final mac = addressBytes('01:23:45:67:89:AB');
    expect(socketAddress(mac, 19), unhex('1f00ab89674523011300'));
    expect(
      socketAddress(mac, 1, sdp: true),
      unhex('1f000100ab896745230100000000'),
    );
  });
  for (final android in [true, false]) {
    test(
      'Linux native socket I/O and concurrent changes, android=$android',
      () async {
        final (a, b) = socketPair();
        final results = await Future.wait([
          Isolate.run(() => desktopPeer(a, android)),
          Isolate.run(() => otherPeer(b, android)),
        ]);
        for (final result in results) {
          expect(result.length, 4);
          expect(
            result.singleWhere((r) => r['id'] == 'long')['body'],
            'ação 🍃 ' * 16000,
          );
          expect(
            result.singleWhere((r) => r['id'] == 'n')['body'],
            tablet['body'],
          );
          expect(
            result.singleWhere((r) => r['id'] == 'c-b')['body'],
            desktop['body'],
          );
          expect(mergeRows(result, result), result);
        }
      },
      skip: !Platform.isLinux,
    );
  }
  test('Native socket timeout is bounded and detects peer shutdown', () async {
    final (a, b) = socketPair();
    final reader = LinuxLink(a, timeout: 1), sender = LinuxLink(b, timeout: 1);
    try {
      await expectLater(reader.read(1), throwsA(isA<TimeoutException>()));
      await sender.close();
      expect(await reader.read(1), isEmpty);
    } finally {
      await reader.close();
      await sender.close();
    }
  }, skip: !Platform.isLinux);
}
