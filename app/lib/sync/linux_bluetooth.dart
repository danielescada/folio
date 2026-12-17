// Linux Bluetooth sockets via dart:ffi. All blocking calls execute in a
// worker isolate. No shell command, daemon of our own or TCP listener.
import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:dbus/dbus.dart';
import 'package:ffi/ffi.dart';

import '../library/records.dart';
import 'wire.dart';

Future<Map<String, String>> linuxPaired() async {
  final bus = DBusClient.system();
  try {
    final manager = DBusRemoteObjectManager(
      bus,
      name: 'org.bluez',
      path: DBusObjectPath.root,
    );
    final objects = await manager.getManagedObjects().timeout(
      const Duration(seconds: 6),
    );
    final result = <String, String>{};
    for (final obj in objects.values) {
      final device = obj['org.bluez.Device1'];
      if (device == null || device['Paired']?.asBoolean() != true) continue;
      final mac = device['Address']?.asString();
      if (mac != null)
        result[mac] =
            device['Alias']?.asString() ?? device['Name']?.asString() ?? mac;
    }
    return result;
  } finally {
    await bus.close();
  }
}

Future<List<Entry>> linuxSync(List<Entry> local, Entry args) async {
  final String address = args['address'];
  final wait = args['wait'] as PeerWait?;
  wait?.check();
  if (!(await linuxPaired()).containsKey(address))
    throw StateError('Bluetooth: pairing');
  wait?.check();
  final android = args['android'] == true;
  if (args['listen'] != true)
    return Isolate.run(() => _transfer(local, address, android));

  final server = LinuxLink.bluetooth();
  LinuxLink? peer;
  try {
    server.secure(3);
    peer = await server.acceptPeer(addressBytes(address), 19, wait);
    wait?.connected();
    return await _respond(peer, local);
  } finally {
    await peer?.close();
    await server.close();
  }
}

// File descriptors belong to the process. The caller closes the accepted
// socket after the worker finishes, including isolate startup failures.
Future<List<Entry>> _respond(LinuxLink peer, List<Entry> local) => Isolate.run(
  () => desktopExchange(peer, local, listen: true, android: false),
);

Future<List<Entry>> _transfer(
  List<Entry> local,
  String address,
  bool android,
) async {
  final mac = addressBytes(address);
  final channel = android ? _discover(mac) : 19;
  final endpoint = LinuxLink.bluetooth();
  try {
    endpoint.secure(android ? 2 : 3);
    endpoint.connect(mac, channel);
    return await desktopExchange(
      endpoint,
      local,
      listen: false,
      android: android,
    );
  } finally {
    await endpoint.close();
  }
}

Uint8List addressBytes(String address) {
  if (!RegExp(r'^(?:[\da-fA-F]{2}:){5}[\da-fA-F]{2}$').hasMatch(address)) {
    throw const FormatException('Bluetooth address');
  }
  return Uint8List.fromList(
    address.split(':').reversed.map((s) => int.parse(s, radix: 16)).toList(),
  );
}

Uint8List discoveryQuery() {
  final hex = serviceId.replaceAll('-', '');
  return Uint8List.fromList([
    6, 0, 1, 0, 27, // ServiceSearchAttributeRequest, transaction 1
    0x35, 17, 0x1c,
    for (var i = 0; i < 32; i += 2)
      int.parse(hex.substring(i, i + 2), radix: 16),
    255, 255, 0x35, 3, 9, 0, 4, 0, // ProtocolDescriptorList, no continuation
  ]);
}

int channelFromReply(Uint8List bytes) {
  if (bytes.length >= 8 && bytes[0] == 7 && bytes[1] == 0 && bytes[2] == 1) {
    final data = ByteData.sublistView(bytes);
    final end = 7 + data.getUint16(5);
    if (end < bytes.length && data.getUint16(3) == bytes.length - 5) {
      for (int i = 7; i + 4 < end; i++) {
        if (data.getUint32(i) == 0x19000308 &&
            bytes[i + 4] >= 1 &&
            bytes[i + 4] <= 30)
          return bytes[i + 4];
      }
    }
  }
  throw const FormatException(
    'Toque em Receber no Android / Tap Receive on Android',
  );
}

int _discover(Uint8List mac) {
  final sdp = LinuxLink.bluetooth(sdp: true);
  try {
    sdp.connect(mac, 1, sdp: true);
    sdp._write(discoveryQuery());
    return channelFromReply(sdp._read(65535));
  } finally {
    sdp._dispose();
  }
}

// Linux ABI: sockaddr_rc = family, bdaddr, channel, padding.
// sockaddr_l2 = family, little-endian PSM, bdaddr, CID, type, padding.
Uint8List socketAddress(Uint8List mac, int port, {bool sdp = false}) {
  if (mac.length != 6) throw const FormatException('Bluetooth address');
  final bytes = Uint8List(sdp ? 14 : 10);
  final data = ByteData.sublistView(bytes)..setUint16(0, 31, Endian.host);
  bytes.setAll(sdp ? 4 : 2, mac);
  if (sdp) {
    data.setUint16(2, port, Endian.little);
  } else {
    bytes[8] = port;
  }
  return bytes;
}

final _lib = DynamicLibrary.process();
typedef _AddressCall = Int32 Function(Int32, Pointer<Uint8>, Uint32);
typedef _Address = int Function(int, Pointer<Uint8>, int);
typedef _Io = IntPtr Function(Int32, Pointer<Uint8>, UintPtr, Int32);
typedef _IoCall = int Function(int, Pointer<Uint8>, int, int);
final _socket = _lib
    .lookupFunction<
      Int32 Function(Int32, Int32, Int32),
      int Function(int, int, int)
    >('socket');
final _connect = _lib.lookupFunction<_AddressCall, _Address>('connect');
final _bind = _lib.lookupFunction<_AddressCall, _Address>('bind');
final _listen = _lib
    .lookupFunction<Int32 Function(Int32, Int32), int Function(int, int)>(
      'listen',
    );
final _accept = _lib
    .lookupFunction<
      Int32 Function(Int32, Pointer<Uint8>, Pointer<Uint32>, Int32),
      int Function(int, Pointer<Uint8>, Pointer<Uint32>, int)
    >('accept4');
final _setOption = _lib
    .lookupFunction<
      Int32 Function(Int32, Int32, Int32, Pointer<Uint8>, Uint32),
      int Function(int, int, int, Pointer<Uint8>, int)
    >('setsockopt');
final _send = _lib.lookupFunction<_Io, _IoCall>('send');
final _recv = _lib.lookupFunction<_Io, _IoCall>('recv');
final _close = _lib.lookupFunction<Int32 Function(Int32), int Function(int)>(
  'close',
);
final _errno = _lib
    .lookupFunction<Pointer<Int32> Function(), Pointer<Int32> Function()>(
      '__errno_location',
    );
final _poll = _lib
    .lookupFunction<
      Int32 Function(Pointer<Int32>, UnsignedLong, Int32),
      int Function(Pointer<Int32>, int, int)
    >('poll');
final _getOption = _lib
    .lookupFunction<
      Int32 Function(Int32, Int32, Int32, Pointer<Int32>, Pointer<Uint32>),
      int Function(int, int, int, Pointer<Int32>, Pointer<Uint32>)
    >('getsockopt');
const _flags = 0x80000 | 0x800; // SOCK_CLOEXEC | SOCK_NONBLOCK
const _in = 1, _out = 4, _interrupted = 4, _again = 11, _inProgress = 115;

Never _failure(String action, int code) => throw SocketException(
  'Bluetooth: $action',
  osError: OSError('Linux', code),
);
int _checked(int result, String action) {
  if (result < 0) _failure(action, _errno().value);
  return result;
}

class LinuxLink implements Link {
  LinuxLink(this._fd, {this.timeout = 45});
  factory LinuxLink.bluetooth({bool sdp = false}) {
    final fd = _checked(
      _socket(31, (sdp ? 5 : 1) | _flags, sdp ? 0 : 3),
      'socket',
    );
    return LinuxLink(fd, timeout: sdp ? 12 : 45);
  }
  final int timeout;
  int _fd;

  // Signals (including VM profiling) must not abort an in-flight transfer
  // or reset its timeout. pollfd contains int fd, short events, short revents.
  int _ready(int event, String action, int Function() operation) =>
      using((arena) {
        final descriptor = arena<Int32>(2);
        descriptor[0] = _fd;
        descriptor.cast<Int16>()[2] = event;
        final clock = Stopwatch()..start();
        while (true) {
          final ms = timeout * 1000 - clock.elapsedMilliseconds;
          if (ms <= 0) throw TimeoutException('Bluetooth: $action');
          final count = _poll(descriptor, 1, ms);
          if (count == 0) throw TimeoutException('Bluetooth: $action');
          if (count < 0) {
            final code = _errno().value;
            if (code == _interrupted) continue;
            _failure('poll', code);
          }
          final result = operation();
          if (result >= 0) return result;
          final code = _errno().value;
          if (code != _interrupted && code != _again) _failure(action, code);
        }
      });

  void secure(int level) => using((arena) {
    final setting = arena<Uint8>(2);
    setting[0] = level;
    _checked(_setOption(_fd, 274, 4, setting, 2), 'BT_SECURITY');
  });

  void connect(Uint8List mac, int port, {bool sdp = false}) => using((arena) {
    final bytes = socketAddress(mac, port, sdp: sdp);
    final address = arena<Uint8>(bytes.length);
    address.asTypedList(bytes.length).setAll(0, bytes);
    if (_connect(_fd, address, bytes.length) == 0) return;
    final code = _errno().value;
    if (code != _inProgress && code != _interrupted) _failure('connect', code);
    final error = arena<Int32>();
    final size = arena<Uint32>()..value = sizeOf<Int32>();
    _ready(
      _out,
      'connect',
      () => _getOption(_fd, 1, 4, error, size),
    ); // SO_ERROR
    if (error.value != 0) _failure('connect', error.value);
  });

  Future<LinuxLink> acceptPeer(Uint8List mac, int channel, PeerWait? wait) =>
      using((arena) async {
        final bytes = socketAddress(Uint8List(6), channel);
        final info = arena<Uint8>(bytes.length);
        info.asTypedList(bytes.length).setAll(0, bytes);
        _checked(_bind(_fd, info, bytes.length), 'bind');
        _checked(_listen(_fd, 1), 'listen');
        final length = arena<Uint32>()..value = bytes.length;
        // The listener is nonblocking. Yield between attempts so Cancel can be
        // handled without killing an isolate or abandoning a native descriptor.
        final clock = Stopwatch()..start();
        int fd;
        while (true) {
          wait?.check();
          if (clock.elapsed.inSeconds >= timeout)
            throw TimeoutException('Bluetooth: accept');
          length.value = bytes.length;
          fd = _accept(_fd, info, length, _flags);
          if (fd >= 0) break;
          final error = _errno().value;
          if (error != _again && error != _interrupted)
            _failure('accept', error);
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
        if (length.value < 9 ||
            mac.length != 6 ||
            !Iterable<int>.generate(6).every((i) => mac[i] == info[2 + i])) {
          _close(fd);
          throw const SocketException('Bluetooth: unexpected device');
        }
        return LinuxLink(fd);
      });

  Uint8List _read(int maximum) => using((arena) {
    final data = arena<Uint8>(maximum);
    final count = _ready(_in, 'receive', () => _recv(_fd, data, maximum, 0));
    return Uint8List.fromList(data.asTypedList(count));
  });
  void _write(Uint8List bytes) => using((arena) {
    final data = arena<Uint8>(bytes.length);
    data.asTypedList(bytes.length).setAll(0, bytes);
    var offset = 0;
    while (offset < bytes.length) {
      final n = _ready(
        _out,
        'send',
        () => _send(_fd, data + offset, bytes.length - offset, 0x4000),
      ); // MSG_NOSIGNAL
      if (n == 0) throw const SocketException('Bluetooth: EOF');
      offset += n;
    }
  });
  @override
  Future<Uint8List> read(int maximum) async => _read(maximum);
  @override
  Future<void> write(Uint8List bytes) async => _write(bytes);
  void _dispose() {
    if (_fd >= 0) _close(_fd);
    _fd = -1;
  }

  @override
  Future<void> close() async => _dispose();
}
