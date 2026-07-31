import 'package:fpdart/fpdart.dart';

sealed class Failure implements Exception {
  const Failure(this.message);
  final String message;

  @override
  String toString() => message;
}

class CacheFailure extends Failure {
  const CacheFailure([super.message = 'Local storage error']);
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'Record not found']);
}

Failure failureFrom(Object error) {
  if (error is Failure) return error;
  return CacheFailure(error.toString());
}

typedef Result<T> = Either<Failure, T>;
