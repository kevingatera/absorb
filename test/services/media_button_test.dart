import 'dart:async';

import 'package:absorb/services/audio_player_service.dart';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class RecordingHandler extends AudioPlayerHandler {
  int skips = 0;

  // With no audio source, the player changes state but play never completes.
  @override
  Future<void> play() async {
    unawaited(player.play());
  }

  @override
  Future<void> fastForward() async {
    skips++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.absorb.audio_diag');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late RecordingHandler handler;
  int key = 127;

  setUp(() async {
    AudioPlayerHandler.debugOnAndroid = true;
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => {'lastKeyCode': key, 'lastKeyAgeMs': 1},
    );
    handler = RecordingHandler();
    await handler.play();
  });

  tearDown(() async {
    AudioPlayerHandler.debugOnAndroid = false;
    messenger.setMockMethodCallHandler(channel, null);
    await handler.player.dispose();
  });

  for (final gap in [353, 800]) {
    test('FreeBuds removal sends two pauses ${gap}ms apart', () async {
      key = 127;
      expect(handler.player.playing, isTrue);
      final position = handler.player.position;
      await handler.click();
      await Future<void>.delayed(Duration(milliseconds: gap));
      await handler.click();
      await Future<void>.delayed(const Duration(milliseconds: 450));
      expect(handler.skips, 0);
      expect(handler.player.playing, isFalse);
      expect(handler.player.position, position);
    });
  }

  test('resuming playback allows the next removal to pause again', () async {
    key = 127;
    await handler.click();
    await Future<void>.delayed(const Duration(milliseconds: 450));
    expect(handler.player.playing, isFalse);
    key = 126;
    await handler.click();
    expect(handler.player.playing, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 650));
    key = 127;
    await handler.click();
    await Future<void>.delayed(const Duration(milliseconds: 450));
    expect(handler.player.playing, isFalse);
  });

  test('two play/pause toggles still skip forward', () async {
    key = 85;
    await handler.click();
    await handler.click();
    await Future<void>.delayed(const Duration(milliseconds: 450));
    expect(handler.skips, 1);
    expect(handler.player.playing, isTrue);
  });

  test('hardware next skips immediately', () async {
    await handler.click(MediaButton.next);
    expect(handler.skips, 1);
  });
}
