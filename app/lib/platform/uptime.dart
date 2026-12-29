import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

@Native<Int Function(Int, Pointer<Void>)>(symbol: 'clock_gettime', isLeaf: true)
external int _clockGetTime(int clock, Pointer<Void> time);

/// `CLOCK_BOOTTIME` of Linux and Android, `CLOCK_MONOTONIC` of Apple.
final int _clock = Platform.isIOS || Platform.isMacOS ? 6 : 7;

/// How long the phone has been on, asleep or not. No setting moves it, unlike
/// the hour. It begins again when the phone does.
Duration readUptime() {
  // Two numbers of the machine's own width: seconds, then nanoseconds.
  final time = Uint8List(16);
  if (_clockGetTime(_clock, time.address.cast()) != 0) {
    throw StateError('This phone has no uptime'); // not shown: a fault
  }
  final data = ByteData.sublistView(time);
  final (seconds, nanoseconds) = sizeOf<Long>() == 8
      ? (data.getInt64(0, .host), data.getInt64(8, .host))
      : (data.getInt32(0, .host), data.getInt32(4, .host));
  return Duration(seconds: seconds, microseconds: nanoseconds ~/ 1000);
}
