import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/auth_repository.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit({required this.repository}) : super(const AuthState());

  final AuthRepository repository;

  Future<void> restoreSession() async {
    final session = await repository.loadStoredSession();
    if (isClosed) return;

    if (session == null) {
      emit(state.copyWith(clearSession: true, restored: true));
      return;
    }

    emit(
      state.copyWith(
        user: session.user,
        token: session.token,
        restored: true,
        clearError: true,
      ),
    );
  }

  Future<bool> login({required String email, required String password}) =>
      _authenticate(
        AuthForm.login,
        () => repository.login(email: email, password: password),
      );

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) => _authenticate(
    AuthForm.register,
    () => repository.register(
      name: name,
      email: email,
      password: password,
      passwordConfirmation: passwordConfirmation,
    ),
  );

  Future<bool> _authenticate(
    AuthForm form,
    Future<AuthSession> Function() submit,
  ) async {
    if (state.isSubmitting || isClosed) return false;
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final session = await submit();
      if (isClosed) return false;
      emit(
        state.copyWith(
          user: session.user,
          token: session.token,
          isSubmitting: false,
          restored: true,
          clearError: true,
        ),
      );
      return true;
    } catch (error) {
      if (isClosed) return false;
      final message = error is AuthException
          ? error.message
          : switch (form) {
              AuthForm.login => 'Gagal masuk ke akun.',
              AuthForm.register => 'Gagal membuat akun baru.',
            };
      emit(
        state.copyWith(
          isSubmitting: false,
          failure: (form: form, message: message),
        ),
      );
      return false;
    }
  }

  Future<void> logout() async {
    await repository.logout();
    if (isClosed) return;
    emit(state.copyWith(clearSession: true, clearError: true, restored: true));
  }

  void clearError() {
    if (state.failure == null) return;
    emit(state.copyWith(clearError: true));
  }
}
