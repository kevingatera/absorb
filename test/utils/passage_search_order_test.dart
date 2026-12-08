import 'package:absorb/services/sync_point_store.dart';
import 'package:absorb/utils/passage_match.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('with no sync points the estimate is the audio fraction of the book', () {
    // 3 hours into a 10 hour book of 80 sections.
    expect(SyncPointEstimator.sectionAt(10800, 36000, 80, const []), closeTo(24, 0.001));
  });

  test('sync points either side of the playhead steer the estimate', () {
    const points = [
      SyncPoint(t: 3600, si: 10, off: 0, src: 'r'),
      SyncPoint(t: 7200, si: 30, off: 0, src: 'r'),
    ];
    // Halfway between the two points, not 15% of the way through the book.
    expect(SyncPointEstimator.sectionAt(5400, 36000, 80, points), closeTo(20.5, 0.001));
  });

  test('hinted sections come first, then the rest nearest the estimate', () {
    expect(passageSearchOrder(8, [6], 2.6), [6, 2, 3, 1, 4, 0, 5, 7]);
    expect(passageSearchOrder(4, [2], null), [2, 0, 1, 3]);
  });
}
