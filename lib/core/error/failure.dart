/// Sealed-ish failure hierarchy used across repositories instead of throwing
/// raw exceptions into the UI layer.
sealed class Failure {
  const Failure(this.message);

  final String message;
}

class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'No internet connection']);
}

class AuthFailure extends Failure {
  const AuthFailure([super.message = 'Authentication failed']);
}

class ServerFailure extends Failure {
  const ServerFailure(super.message, {this.statusCode});

  final int? statusCode;
}

class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'Something went wrong']);
}

/// Minimal Result type so repositories can return either data or a
/// [Failure] without throwing across layer boundaries.
sealed class Result<T> {
  const Result();
}

class Success<T> extends Result<T> {
  const Success(this.data);

  final T data;
}

class Failed<T> extends Result<T> {
  const Failed(this.failure);

  final Failure failure;
}
