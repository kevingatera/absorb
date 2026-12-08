enum _FollowMode { following, browsing, returning }

class ReadAlongFollow {
  _FollowMode _mode = _FollowMode.following;
  bool _wasPlaying = false;

  bool get browsing => _mode == _FollowMode.browsing;
  bool get returning => _mode == _FollowMode.returning;

  void browse({required bool playing}) {
    _wasPlaying = playing;
    _mode = _FollowMode.browsing;
  }

  void caughtUp() => _mode = _FollowMode.following;

  // The next idle tick handles a return, even if one was running at the tap.
  void requestReturn() => _mode = _FollowMode.returning;

  bool updatePlayback(bool playing) {
    final resumed = playing && !_wasPlaying;
    _wasPlaying = playing;
    if (!browsing || !resumed) return false;
    requestReturn();
    return true;
  }

  bool takeReturn() {
    if (!returning) return false;
    caughtUp();
    return true;
  }
}
