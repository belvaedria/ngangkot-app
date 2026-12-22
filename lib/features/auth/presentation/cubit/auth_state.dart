import '../../data/models/auth_user.dart';

enum AuthForm { login, register }

typedef AuthFailure = ({AuthForm form, String message});

class AuthState {
  const AuthState({
    this.user,
    this.token,
    this.isSubmitting = false,
    this.failure,
    this.restored = false,
  });

  final AuthUser? user;
  final String? token;
  final bool isSubmitting;
  final AuthFailure? failure;
  final bool restored;

  bool get isAuthenticated => user != null && (token ?? '').isNotEmpty;

  String get greetingName {
    final name = user?.name.trim() ?? '';
    if (!isAuthenticated || name.isEmpty) return 'Wargi';
    return name.split(RegExp(r'\s+')).first;
  }

  String? errorFor(AuthForm form) =>
      failure?.form == form ? failure?.message : null;

  AuthState copyWith({
    AuthUser? user,
    String? token,
    bool clearSession = false,
    bool? isSubmitting,
    AuthFailure? failure,
    bool clearError = false,
    bool? restored,
  }) {
    return AuthState(
      user: clearSession ? null : (user ?? this.user),
      token: clearSession ? null : (token ?? this.token),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      failure: clearError ? null : (failure ?? this.failure),
      restored: restored ?? this.restored,
    );
  }
}
