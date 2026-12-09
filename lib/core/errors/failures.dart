/// Domain-level failure types returned by repositories and use cases.
///
/// Failures are immutable value objects — never thrown across the domain
/// boundary. Data sources throw typed [Esp32DataException]s which the
/// repository layer maps into these failures.
library;

/// Base class for every failure HomeCore can surface to the UI.
sealed class Failure {
  const Failure(this.message, {this.nodeIp});

  /// Human-readable description (already user friendly).
  final String message;

  /// ESP32 node the failure relates to, when applicable.
  final String? nodeIp;

  @override
  String toString() =>
      '$runtimeType(${nodeIp ?? '-'}): $message';
}

/// The ESP32 node could not be reached (DNS/socket level).
final class UnreachableFailure extends Failure {
  const UnreachableFailure(
    super.message, {
    super.nodeIp,
  });
}

/// The ESP32 node accepted the connection but did not answer in time.
final class TimeoutFailure extends Failure {
  const TimeoutFailure(
    super.message, {
    super.nodeIp,
  });
}

/// The node answered with a non-2xx HTTP status or malformed payload.
final class ProtocolFailure extends Failure {
  const ProtocolFailure(
    super.message, {
    super.nodeIp,
  });
}

/// Local persistence (shared_preferences) failed.
final class StorageFailure extends Failure {
  const StorageFailure(super.message);
}

/// A referenced room/device/scene does not exist.
final class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message);
}

/// Anything unexpected (defensive catch-all).
final class UnexpectedFailure extends Failure {
  const UnexpectedFailure(super.message);
}
