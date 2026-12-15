import '../../data/models/auth_user.dart';

class AuthState {
  const AuthState({
    this.user,
    this.token,
    this.isSubmitting = false,
    this.errorMessage,
    this.restored = false,
  });

  final AuthUser? user;
  final String? token;
  final bool isSubmitting;
  final String? errorMessage;
  final bool restored;

  bool get isAuthenticated => user != null && (token ?? '').isNotEmpty;

  AuthState copyWith({
    AuthUser? user,
    String? token,
    bool clearSession = false,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
    bool? restored,
  }) {
    return AuthState(
      user: clearSession ? null : (user ?? this.user),
      token: clearSession ? null : (token ?? this.token),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      restored: restored ?? this.restored,
    );
  }
}
