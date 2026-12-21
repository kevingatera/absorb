import 'dart:io';

import 'package:absorb/services/blob_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('a value still in prefs moves to its file on first read', () async {
    final dir = await Directory.systemTemp.createTemp('blobs');
    addTearDown(() => dir.delete(recursive: true));
    BlobStore.resetForTesting();
    BlobStore.openFolder = () async => dir;
    SharedPreferences.setMockInitialValues({'downloads': '{"li_1":{}}'});

    expect(await BlobStore.read('downloads'), '{"li_1":{}}');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('downloads'), isFalse);
    expect(await File('${dir.path}/downloads').readAsString(), '{"li_1":{}}');
  });

  test('the startup check names a prefs key over 16 KB', () async {
    SharedPreferences.setMockInitialValues({
      'big_cache': 'x' * 20 * 1024,
      'progress_li_1': '0.5',
    });
    final prefs = await SharedPreferences.getInstance();

    expect(BlobStore.oversizedPrefs(prefs), ['big_cache']);
  });
}
