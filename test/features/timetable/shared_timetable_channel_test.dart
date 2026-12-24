import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/features/timetable/providers/incoming_file_provider.dart';
import 'package:the_blue_pocket/features/timetable/services/shared_timetable_channel.dart';

const _name = 'com.thebluepocket.app/shared_timetable';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(_name);

  tearDown(
    () =>
        binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
  );

  Future<void> sendFromNative(Uint8List bytes) =>
      binding.defaultBinaryMessenger.handlePlatformMessage(
        _name,
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('opened', bytes),
        ),
        (_) {},
      );

  test('passes on the file the app was started with', () async {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (_) async => Uint8List.fromList([1, 2]),
    );
    final received = <Uint8List>[];

    await SharedTimetableChannel.init(onFile: received.add);

    expect(received.single, [1, 2]);
  });

  test('passes on nothing when the app was not opened with a file', () async {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (_) async => null,
    );
    final received = <Uint8List>[];

    await SharedTimetableChannel.init(onFile: received.add);

    expect(received, isEmpty);
  });

  test('passes on a file opened while the app runs', () async {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (_) async => null,
    );
    final received = <Uint8List>[];
    await SharedTimetableChannel.init(onFile: received.add);

    await sendFromNative(Uint8List.fromList([3]));

    expect(received.single, [3]);
  });

  test('does nothing where no platform answers', () async {
    final received = <Uint8List>[];

    await SharedTimetableChannel.init(onFile: received.add);

    expect(received, isEmpty);
  });

  group('incomingTimetableFileProvider', () {
    test('holds a file until it is taken, then forgets it', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(incomingTimetableFileProvider.notifier);

      expect(notifier.take(), isNull);
      notifier.offer(Uint8List.fromList([9]));

      expect(notifier.take(), [9]);
      expect(notifier.take(), isNull);
    });
  });
}
