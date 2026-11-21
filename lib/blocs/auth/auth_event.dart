import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// Checks whether an existing Google / Firebase session is active.
class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

/// Triggers interactive Google sign-in.
class AuthSignInRequested extends AuthEvent {
  const AuthSignInRequested();
}

/// Signs out the currently authenticated account.
class AuthSignOutRequested extends AuthEvent {
  const AuthSignOutRequested();
}
