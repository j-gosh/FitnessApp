import 'package:equatable/equatable.dart';

/// Base class for all domain-layer failures.
///
/// Extend this to add new failure types. Always add the failure's
/// distinguishing fields to [props] so equality works correctly.
abstract class Failure extends Equatable {
  const Failure();

  /// Explains the failure to the user.
  String get message;

  @override
  List<Object> get props => [];
}

class ServerFailure extends Failure {
  const ServerFailure();

  @override
  String get message => 'Something went wrong. Please try again.';
}

class CacheFailure extends Failure {
  const CacheFailure();

  @override
  String get message => "Couldn't read the data saved on this device.";
}

class NetworkFailure extends Failure {
  const NetworkFailure();

  @override
  String get message =>
      "Can't reach the server. Check your connection and try again.";
}

class AuthFailure extends Failure {
  const AuthFailure(this.message);

  @override
  final String message;

  @override
  List<Object> get props => [message];
}

class ValidationFailure extends Failure {
  const ValidationFailure(this.message);

  @override
  final String message;

  @override
  List<Object> get props => [message];
}
