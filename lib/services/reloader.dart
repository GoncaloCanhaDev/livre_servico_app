/// Runs a screen's reload one at a time: a call while one runs asks for a
/// single run more after it, however many calls come meanwhile. A sync that
/// tells several services at once, each heard by the same card, then reads
/// the rows twice at most instead of once per service, all at the same time.
class Reloader {
  Reloader(this._load);

  final Future<void> Function() _load;
  bool _running = false;
  bool _again = false;

  /// Whether a run is under way (for tests).
  bool get running => _running;

  Future<void> call() async {
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      do {
        _again = false;
        await _load();
      } while (_again);
    } finally {
      _running = false;
    }
  }
}
