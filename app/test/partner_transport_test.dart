import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/features/partner_mode/data/partner_transport.dart';

/// In-memory implementation of the seam: no sockets, no crypto, no UI.
class FakeFrameTransport implements PartnerFrameTransport {
  FakeFrameTransport({Completer<PartnerFrame>? receive})
    : _receive = receive ?? Completer<PartnerFrame>();

  final Completer<PartnerFrame> _receive;
  final sent = <PartnerFrame>[];
  bool closed = false;
  bool destroyed = false;

  void complete(PartnerFrame frame) => _receive.complete(frame);

  @override
  Future<void> send(int type, List<int> payload) async {
    sent.add(PartnerFrame(type: type, payload: payload));
  }

  @override
  Future<PartnerFrame> receive() => _receive.future;

  @override
  Future<void> closeGracefully() async => closed = true;

  @override
  void destroy() => destroyed = true;
}

void main() {
  group('partner framing codec', () {
    test(
      'encodePartnerFrame writes 1 type byte + big-endian length + payload',
      () {
        final bytes = encodePartnerFrame(0x03, [1, 2, 3]);
        expect(bytes, [0x03, 0, 0, 0, 3, 1, 2, 3]);
      },
    );

    test('decoder reassembles a frame split across arbitrary chunks', () async {
      final input = StreamController<List<int>>();
      final decoder = PartnerFrameDecoder(input.stream);
      final whole = encodePartnerFrame(0x01, [10, 20, 30, 40]);

      // Header arrives in three pieces; payload in two more.
      input.add(whole.sublist(0, 2));
      input.add(whole.sublist(2, 5));
      input.add(whole.sublist(5, 7));
      input.add(whole.sublist(7));

      final frame = await decoder.nextFrame();
      expect(frame.type, 0x01);
      expect(frame.payload, [10, 20, 30, 40]);
      await decoder.dispose();
      await input.close();
    });

    test('decoder reads two frames delivered in one chunk', () async {
      final input = StreamController<List<int>>();
      final decoder = PartnerFrameDecoder(input.stream);
      input.add([
        ...encodePartnerFrame(0x02, [7]),
        ...encodePartnerFrame(0x04, [8, 9]),
      ]);

      final first = await decoder.nextFrame();
      final second = await decoder.nextFrame();
      expect(first.type, 0x02);
      expect(first.payload, [7]);
      expect(second.type, 0x04);
      expect(second.payload, [8, 9]);
      await decoder.dispose();
      await input.close();
    });

    test('oversized frame is refused without waiting for payload', () async {
      final input = StreamController<List<int>>();
      final decoder = PartnerFrameDecoder(input.stream);
      final over = ByteData(5)
        ..setUint8(0, 0x03)
        ..setUint32(1, partnerMaxFrameBytes + 1);
      input.add(over.buffer.asUint8List());

      await expectLater(
        decoder.nextFrame(),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            'Frame too large — refusing',
          ),
        ),
      );
      await decoder.dispose();
      await input.close();
    });

    test('graceful close keeps buffered frames readable', () async {
      final input = StreamController<List<int>>();
      final decoder = PartnerFrameDecoder(input.stream);
      input.add(encodePartnerFrame(0x04, [1]));
      // Do not await close(): the decoder's StreamIterator pauses its
      // subscription, so the done event is delivered only once we read.
      unawaited(input.close()); // FIN after the last frame

      final frame = await decoder.nextFrame();
      expect(frame.type, 0x04);
      expect(frame.payload, [1]);
      await expectLater(
        decoder.nextFrame(),
        throwsA(
          isA<SocketException>().having(
            (e) => e.message,
            'message',
            'Connection closed mid-frame',
          ),
        ),
      );
      await decoder.dispose();
    });
  });

  group('injectable transport seam', () {
    test('fake transport can be driven to completion', () async {
      final fake = FakeFrameTransport();
      fake.complete(const PartnerFrame(type: 0x04, payload: [1]));
      final frame = await receiveWithTimeout(
        fake,
        timeout: Duration(seconds: 1),
      );
      expect(frame.type, 0x04);
      expect(frame.payload, [1]);
    });

    test('timeout drops the cached transport and throws', () async {
      final fake = FakeFrameTransport(); // receive() never completes
      var dropped = false;
      await expectLater(
        receiveWithTimeout(
          fake,
          timeout: const Duration(milliseconds: 20),
          onTimeout: () => dropped = true,
        ),
        throwsA(isA<TimeoutException>()),
      );
      expect(dropped, isTrue);
    });

    test('close semantics are explicit on the interface', () async {
      final fake = FakeFrameTransport();
      await fake.closeGracefully();
      fake.destroy();
      expect(fake.closed, isTrue);
      expect(fake.destroyed, isTrue);
    });
  });
}
