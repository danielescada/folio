import 'dart:convert';
import 'dart:typed_data';
import 'dart:math' as math;

import '../library/records.dart';

const serviceId = 'ae7867d3-5429-4cb6-8312-354c5f5ddcb5';
const _magic = 0x464f4c31; // FOL1
const _ack = 0x4f4b4159; // OKAY
const chunkSize = 65536;

abstract interface class Link {
  Future<Uint8List> read(int maximum);
  Future<void> write(Uint8List bytes);
  Future<void> close();
}

Future<Uint8List> _exact(Link link, int size) async {
  final bytes = Uint8List(size);
  var pos = 0;
  while (pos < size) {
    final chunk = await link.read(math.min(size - pos, chunkSize));
    if (chunk.isEmpty || chunk.length > size - pos)
      throw const FormatException('Bluetooth: EOF');
    bytes.setAll(pos, chunk);
    pos += chunk.length;
  }
  return bytes;
}

Future<void> sendLibrary(Link link, List<Entry> rows) async {
  final data = encodeDocument(rows);
  final header = ByteData(8)
    ..setUint32(0, _magic)
    ..setUint32(4, data.length);
  await link.write(header.buffer.asUint8List());
  for (var start = 0; start < data.length; start += chunkSize) {
    await link.write(
      Uint8List.sublistView(
        data,
        start,
        math.min(start + chunkSize, data.length),
      ),
    );
  }
}

Future<List<Entry>> receiveLibrary(Link link) async {
  final header = ByteData.sublistView(await _exact(link, 8));
  final size = header.getUint32(4);
  if (header.getUint32(0) != _magic || size < 2 || size > limit)
    throw const FormatException('FOL1');
  return checkedRows(jsonDecode(utf8.decode(await _exact(link, size))));
}

// The desktop initiates the radio connection to Android but acts as
// the protocol responder, as in the original FOL1 protocol.
Future<List<Entry>> desktopExchange(
  Link link,
  List<Entry> local, {
  required bool listen,
  required bool android,
}) async {
  final responds = listen || android;
  if (!responds) await sendLibrary(link, local);
  final rows = mergeRows(local, await receiveLibrary(link));
  if (responds) await sendLibrary(link, rows);
  if (android &&
      ByteData.sublistView(await _exact(link, 4)).getUint32(0) != _ack) {
    throw const FormatException('Bluetooth: ACK');
  }
  return rows;
}

Future<Entry> androidExchange(
  Link link,
  List<Entry> local,
  Future<Entry> Function(List<Entry>) commit,
) async {
  await sendLibrary(link, local);
  final rows = await receiveLibrary(link);
  final index = {for (final r in rows) r['id']: r};
  for (final row in local) {
    final item = index[row['id']];
    if (item == null ||
        (row['deleted'] == true && item['deleted'] != true) ||
        (item['rev'] != row['rev'] && !item['past'].contains(row['rev']))) {
      throw const FormatException('Missing revision');
    }
  }
  final state = await commit(rows);
  // The local revision already changed. Never return a stale state to
  // the editor if the peer disconnects during the final acknowledgment.
  try {
    await link.write((ByteData(4)..setUint32(0, _ack)).buffer.asUint8List());
  } catch (_) {
    state['ackLost'] = true;
  }
  return state;
}
