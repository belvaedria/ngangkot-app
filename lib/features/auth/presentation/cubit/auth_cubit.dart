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

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final session = await repository.login(
        email: email,
        password: password,
      );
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
    } on AuthException catch (error) {
      if (!isClosed) {
        emit(state.copyWith(isSubmitting: false, errorMessage: error.message));
      }
      return false;
    } catch (_) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isSubmitting: false,
            errorMessage: 'Gagal masuk ke akun.',
          ),
        );
      }
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final session = await repository.register(
        name: name,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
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
    } on AuthException catch (error) {
      if (!isClosed) {
        emit(state.copyWith(isSubmitting: false, errorMessage: error.message));
      }
      return false;
    } catch (_) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isSubmitting: false,
            errorMessage: 'Gagal membuat akun baru.',
          ),
        );
      }
      return false;
    }
  }

  Future<void> logout() async {
    await repository.logout();
    if (isClosed) return;
    emit(state.copyWith(clearSession: true, clearError: true, restored: true));
  }

  void clearError() {
    emit(state.copyWith(clearError: true));
  }
}
