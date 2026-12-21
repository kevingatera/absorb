import 'package:absorb/services/read_along_follow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('playing again after browsing requests a return to narration', () {
    final follow = ReadAlongFollow();

    follow.browse(playing: true);
    expect(follow.updatePlayback(true), isFalse);
    expect(follow.browsing, isTrue);

    follow.updatePlayback(false);
    follow.browse(playing: false);
    expect(follow.takeReturn(), isFalse);

    expect(follow.updatePlayback(true), isTrue);
    expect(follow.browsing, isFalse);
    expect(follow.updatePlayback(true), isFalse);
    expect(follow.takeReturn(), isTrue);
    expect(follow.takeReturn(), isFalse);
  });

  test('back to narration after browsing returns once, on the next tick', () {
    final follow = ReadAlongFollow();

    follow.browse(playing: false);
    expect(follow.browsing, isTrue);

    follow.requestReturn();
    expect(follow.browsing, isFalse);
    expect(follow.returning, isTrue);

    expect(follow.takeReturn(), isTrue);
    expect(follow.returning, isFalse);
    expect(follow.takeReturn(), isFalse);
  });
}
