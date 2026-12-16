import '../error/app_exception.dart';

/// A tiny Result type. Use cases return `Future<Result<T>>` instead of
/// throwing, so every caller has to deal with the failure case.
sealed class Result<T> {
  const Result();

  bool get isSuccess => this is Success<T>;
  bool get isFailure => this is Failure<T>;

  T? get valueOrNull => this is Success<T> ? (this as Success<T>).value : null;
  AppException? get errorOrNull =>
      this is Failure<T> ? (this as Failure<T>).error : null;

  R fold<R>(
      R Function(T value) onSuccess, R Function(AppException error) onFailure) {
    return switch (this) {
      Success<T>(value: final v) => onSuccess(v),
      Failure<T>(error: final e) => onFailure(e),
    };
  }

  static Future<Result<T>> guard<T>(Future<T> Function() body) async {
    try {
      return Success<T>(await body());
    } on AppException catch (e) {
      return Failure<T>(e);
    } catch (e) {
      return Failure<T>(AppException(e.toString()));
    }
  }
}

final class Success<T> extends Result<T> {
  const Success(this.value);
  final T value;
}

final class Failure<T> extends Result<T> {
  const Failure(this.error);
  final AppException error;
}
