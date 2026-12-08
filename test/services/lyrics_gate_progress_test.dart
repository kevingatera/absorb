import 'package:absorb/services/lyrics_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('runway progress never moves back while the playhead eats the lead', () {
    // 30s of 60s banked, then playback moves on and only 24s are left ahead.
    var shown = LyricsService.gateProgressAfter(0, 30, 60);
    expect(shown, 0.5);
    shown = LyricsService.gateProgressAfter(shown, 24, 60);
    expect(shown, 0.5);
    // The device's rate comes in and the need drops to 20s: forward.
    expect(LyricsService.gateProgressAfter(shown, 24, 20), 1.0);
  });
}
