import '../error/app_failure.dart';

/// A tiny Result type. Use cases return `Future<Result<T>>` instead of
/// throwing, so every caller has to deal with the failure case.
///
/// The failure it carries is [AppFailure], the same contract the rest of the
/// app answers with (Either<AppFailure, T>): one failure type, one place a code
/// becomes a kind. Before this the workouts feature carried an AppException
/// here, so a caller that wanted to know whether a failure was a network one had
/// to read the code string itself, while every other feature could ask the kind.
sealed class Result<T> {
  const Result();

  bool get isSuccess => this is Success<T>;
  bool get isFailure => this is Failure<T>;

  T? get valueOrNull => this is Success<T> ? (this as Success<T>).value : null;
  AppFailure? get failureOrNull =>
      this is Failure<T> ? (this as Failure<T>).failure : null;

  R fold<R>(
      R Function(T value) onSuccess, R Function(AppFailure failure) onFailure) {
    return switch (this) {
      Success<T>(value: final v) => onSuccess(v),
      Failure<T>(failure: final f) => onFailure(f),
    };
  }

  static Future<Result<T>> guard<T>(Future<T> Function() body) async {
    try {
      return Success<T>(await body());
    } catch (error) {
      return Failure<T>(AppFailure.from(error));
    }
  }
}

final class Success<T> extends Result<T> {
  const Success(this.value);
  final T value;
}

final class Failure<T> extends Result<T> {
  const Failure(this.failure);
  final AppFailure failure;
}
