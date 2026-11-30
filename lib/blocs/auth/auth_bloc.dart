import 'package:flutter_bloc/flutter_bloc.dart';

import '../../services/auth/auth_service.dart';
import '../../services/backup/auto_backup_scheduler.dart';
import '../../services/logging/app_logger.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthService authService;

  AuthBloc({required this.authService}) : super(const AuthInitial()) {
    on<AuthCheckRequested>(_onAuthCheckRequested);
    on<AuthSignInRequested>(_onAuthSignInRequested);
    on<AuthSignOutRequested>(_onAuthSignOutRequested);
  }

  Future<void> _onAuthCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      final user = await authService.checkCurrentUser();
      if (user != null) {
        await AutoBackupScheduler.syncSchedule(isAuthenticated: true);
        emit(Authenticated(user: user));
      } else {
        await AutoBackupScheduler.syncSchedule(isAuthenticated: false);
        emit(const Unauthenticated());
      }
    } catch (e, st) {
      AppLogger.error('AuthBloc', 'Sign-in check failed', e, st);
      emit(Unauthenticated(errorMessage: 'Sign-in check failed: $e'));
    }
  }

  Future<void> _onAuthSignInRequested(
    AuthSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading(message: 'Signing in with Google...'));
    try {
      final user = await authService.signInWithGoogle();
      await AutoBackupScheduler.syncSchedule(isAuthenticated: true);
      emit(Authenticated(user: user));
    } catch (e, st) {
      final errorStr = e.toString().replaceFirst('Exception: ', '');
      if (errorStr.toLowerCase().contains('cancel')) {
        AppLogger.info('AuthBloc', 'Google sign-in cancelled by user');
        emit(const Unauthenticated());
      } else {
        AppLogger.error('AuthBloc', 'Google sign-in failed', e, st);
        emit(Unauthenticated(errorMessage: errorStr));
      }
    }
  }

  Future<void> _onAuthSignOutRequested(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading(message: 'Signing out...'));
    try {
      await AutoBackupScheduler.cancel();
      await authService.signOut();
      emit(const Unauthenticated());
    } catch (e, st) {
      AppLogger.error('AuthBloc', 'Sign out failed', e, st);
      emit(Unauthenticated(errorMessage: 'Sign out failed: $e'));
    }
  }
}
