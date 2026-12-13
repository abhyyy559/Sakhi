/// Injectable transport seam for the partner wire protocol.
///
/// This file never creates a socket: the framing codec, the buffered
/// decoder and the [PartnerFrameTransport] interface can all be driven with
/// in-memory streams and fake implementations in unit tests. The production
/// socket adapter lives in `partner_sync.dart`, which keeps its existing
/// static API as a façade over this seam.
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

/// One decoded partner frame: a 1-byte type plus its payload.
class PartnerFrame {
  const PartnerFrame({required this.type, required this.payload});

  final int type;
  final List<int> payload;

  @override
  String toString() =>
      'PartnerFrame(type: $type, payload: ${payload.length} B)';
}

/// Largest legal payload (1 MiB). A larger length prefix is refused rather
/// than allocated — the same guard the original socket reader used.
const int partnerMaxFrameBytes = 1024 * 1024;

/// Default per-frame read timeout (90 s), matching `PartnerSync.frameTimeout`.
const Duration defaultPartnerFrameTimeout = Duration(seconds: 90);

/// Encodes one frame as: 1-byte type + 4-byte big-endian length + payload.
Uint8List encodePartnerFrame(int type, List<int> payload) {
  final header = ByteData(5)
    ..setUint8(0, type)
    ..setUint32(1, payload.length, Endian.big);
  return Uint8List.fromList([...header.buffer.asUint8List(), ...payload]);
}

/// Buffered frame decoder over any byte stream (a socket in production, a
/// `StreamController` in tests).
///
/// A [StreamIterator] is used deliberately: bytes that arrived before the
/// peer's FIN stay readable, so a graceful close after the last frame does
/// not lose that frame. This is the exact behaviour of the old private
/// `_SocketReader`, moved behind a testable interface.
class PartnerFrameDecoder {
  PartnerFrameDecoder(
    Stream<List<int>> bytes, {
    this.maxFrameBytes = partnerMaxFrameBytes,
  }) : _it = StreamIterator<List<int>>(bytes);

  final StreamIterator<List<int>> _it;
  final List<int> _buffer = <int>[];
  final int maxFrameBytes;
  bool _disposed = false;

  Future<PartnerFrame> nextFrame() async {
    final header = await _readBytes(5);
    final type = header[0];
    final length = ByteData.sublistView(Uint8List.fromList(header.sublist(1)))
        .getUint32(0, Endian.big);
    if (length > maxFrameBytes) {
      throw const FormatException('Frame too large — refusing');
    }
    final payload = await _readBytes(length);
    return PartnerFrame(type: type, payload: payload);
  }

  Future<List<int>> _readBytes(int n) async {
    while (_buffer.length < n) {
      if (_disposed) throw const SocketException('Reader disposed');
      // false = peer closed; whatever is buffered is all we will ever get.
      if (!await _it.moveNext()) {
        throw const SocketException('Connection closed mid-frame');
      }
      _buffer.addAll(_it.current);
    }
    final out = _buffer.sublist(0, n);
    _buffer.removeRange(0, n);
    return out;
  }

  Future<void> dispose() async {
    _disposed = true;
    await _it.cancel();
  }
}

/// The seam itself. Tests implement this with an in-memory fake; production
/// uses [SocketFrameTransport] from `partner_sync.dart`. No socket, crypto
/// or UI type crosses this boundary.
abstract class PartnerFrameTransport {
  Future<void> send(int type, List<int> payload);

  Future<PartnerFrame> receive();

  /// Flush pending bytes (e.g. the ACK) before closing so the peer never
  /// sees a reset mid-read.
  Future<void> closeGracefully();

  /// Abort immediately, used on protocol errors.
  void destroy();
}

/// Applies the shared timeout + cleanup policy to any transport.
///
/// Keeping this here means the production façade and in-memory fakes exercise
/// identical timeout semantics: on timeout [onTimeout] runs (the production
/// adapter uses it to drop its cached reader) and a [TimeoutException] is
/// thrown with the historical message.
Future<PartnerFrame> receiveWithTimeout(
  PartnerFrameTransport transport, {
  Duration timeout = defaultPartnerFrameTimeout,
  void Function()? onTimeout,
}) {
  return transport.receive().timeout(
    timeout,
    onTimeout: () {
      onTimeout?.call();
      throw TimeoutException('Timed out waiting for partner frame');
    },
  );
}
