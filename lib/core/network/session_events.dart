import 'dart:async';

/// Tells the app that the server no longer accepts the token (401), from anywhere in the
/// network layer. The auth bloc listens and signs the person out.
class SessionEvents {
  final _expired = StreamController<void>.broadcast();

  Stream<void> get expired => _expired.stream;

  void notifyExpired() {
    if (!_expired.isClosed) _expired.add(null);
  }
}
