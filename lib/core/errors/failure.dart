/// The one family of failures reported from below presentation: what went
/// wrong, in terms presentation can word, never a raw transport error.
sealed class Failure implements Exception {
  const Failure();
}

/// The request never reached quran.com or never came back (offline, DNS,
/// TLS, our own timeout).
final class UnreachableFailure extends Failure {
  const UnreachableFailure();
  @override
  String toString() => 'UnreachableFailure';
}

/// quran.com answered with a non-2xx status.
final class ServerFailure extends Failure {
  const ServerFailure(this.status);
  final int status;
  @override
  String toString() => 'ServerFailure($status)';
}

/// A 2xx whose body isn't the shape we expect.
final class BadResponseFailure extends Failure {
  const BadResponseFailure(this.detail);
  final String detail;
  @override
  String toString() => 'BadResponseFailure($detail)';
}
