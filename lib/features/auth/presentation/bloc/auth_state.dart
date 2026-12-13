import 'package:equatable/equatable.dart';
import '../../domain/entities/user_session.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, failure }

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.initial,
    this.session,
    this.errorMessage,
    this.remainingAttempts = 3,
    this.sessionExpired = false,
  });

  final AuthStatus status;
  final UserSession? session;
  final String? errorMessage;
  final int remainingAttempts;
  final bool sessionExpired;

  bool get isLoading => status == AuthStatus.loading;
  bool get isAuthenticated =>
      status == AuthStatus.authenticated && session != null;

  AuthState copyWith({
    AuthStatus? status,
    UserSession? session,
    bool clearSession = false,
    String? errorMessage,
    int? remainingAttempts,
    bool sessionExpired = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      session: clearSession ? null : session ?? this.session,
      errorMessage: errorMessage,
      remainingAttempts: remainingAttempts ?? this.remainingAttempts,
      sessionExpired: sessionExpired,
    );
  }

  @override
  List<Object?> get props => [
    status,
    session,
    errorMessage,
    remainingAttempts,
    sessionExpired,
  ];
}
