/// For a page that can be asked for again while it is still loading: an answer
/// that was asked for earlier never takes the place of a later one.
mixin LatestAnswer {
  int _asked = 0;
  int _taken = 0;

  int ask() => ++_asked;

  /// Whether the answer to [question] is newer than what is on the page.
  bool take(int question) {
    if (question < _taken) return false;
    _taken = question;
    return true;
  }
}
