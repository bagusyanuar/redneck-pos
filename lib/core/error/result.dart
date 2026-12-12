import 'package:redneck_pos/core/error/failure.dart';

/// Explicit outcome wrapper for domain repositories and use cases.
sealed class Result<T> {
  const Result();

  bool get isSuccess => this is Success<T>;
  bool get isErr => this is Err<T>;

  T? get dataOrNull => switch (this) {
    Success<T>(:final data) => data,
    Err<T>() => null,
  };

  Failure? get failureOrNull => switch (this) {
    Success<T>() => null,
    Err<T>(:final failure) => failure,
  };

  R fold<R>({
    required R Function(T data) onSuccess,
    required R Function(Failure failure) onError,
  }) {
    return switch (this) {
      Success<T>(:final data) => onSuccess(data),
      Err<T>(:final failure) => onError(failure),
    };
  }
}

/// Successful [Result] carrying typed [data].
final class Success<T> extends Result<T> {
  const Success(this.data);

  final T data;
}

/// Failed [Result] carrying a typed [failure].
final class Err<T> extends Result<T> {
  const Err(this.failure);

  final Failure failure;
}
