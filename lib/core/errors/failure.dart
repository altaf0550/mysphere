import 'package:fpdart/fpdart.dart';

sealed class Failure {
  const Failure(this.message);
  final String message;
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

typedef Result<T> = Either<Failure, T>;
