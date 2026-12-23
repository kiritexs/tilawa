import 'dart:async';

/// The one family of failures reported from below presentation: what went
/// wrong, in terms presentation can word, never a raw transport error.
sealed class Failure implements Exception {
  const Failure();
}

/// What made a pair of loads fail. `.wait` on a record of futures throws a
/// ParallelWaitError whose errors are wrapped in dart:async's AsyncError, so
/// matching it straight against the failures never hits.
Object causeOf(Object e) => switch (e) {
  ParallelWaitError(errors: (final AsyncError? a, final AsyncError? b)) =>
    (a ?? b)?.error ?? e,
  _ => e,
};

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
