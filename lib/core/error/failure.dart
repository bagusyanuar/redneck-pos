/// Base failure hierarchy for clean error boundaries across domain and data
/// layers without leaking raw SQLite or HTTP exceptions to the UI.
sealed class Failure {
  const Failure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => '$runtimeType(message: $message, code: $code)';
}

/// Failure raised when user input or business rules fail validation.
final class ValidationFailure extends Failure {
  const ValidationFailure(super.message, {super.code});
}

/// Failure raised when local SQLite / Drift persistence fails.
final class DatabaseFailure extends Failure {
  const DatabaseFailure(super.message, {super.code});
}

/// Failure raised when PIN, recovery key, or session verification fails.
final class AuthFailure extends Failure {
  const AuthFailure(
    super.message, {
    super.code,
    this.remainingCooldownSeconds = 0,
  });

  final int remainingCooldownSeconds;
}

/// Failure raised when an expected local record does not exist.
final class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message, {super.code});
}

/// Fallback failure for unexpected errors.
final class UnexpectedFailure extends Failure {
  const UnexpectedFailure(super.message, {super.code});
}
