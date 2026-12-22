import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/auth_entities.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthBootstrapping extends AuthState {
  const AuthBootstrapping();
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated({this.errorMessage});
  final String? errorMessage;

  @override
  List<Object?> get props => [errorMessage];
}

class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.user);
  final AuthUser user;

  @override
  List<Object?> get props => [user];
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._authRepository) : super(const AuthBootstrapping());

  final AuthRepository _authRepository;

  Future<void> bootstrap() async {
    emit(const AuthBootstrapping());
    try {
      final user = await _authRepository.restoreSession();
      if (user == null) {
        emit(const AuthUnauthenticated());
      } else {
        emit(AuthAuthenticated(user));
      }
    } catch (_) {
      emit(const AuthUnauthenticated());
    }
  }

  Future<bool> login({required String email, required String password}) async {
    try {
      final user = await _authRepository.login(
        email: email,
        password: password,
      );
      emit(AuthAuthenticated(user));
      return true;
    } catch (e) {
      emit(AuthUnauthenticated(errorMessage: e.toString()));
      return false;
    }
  }

  void setAuthenticatedUser(AuthUser user) {
    emit(AuthAuthenticated(user));
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    await _authRepository.changePassword(
      oldPassword: oldPassword,
      newPassword: newPassword,
    );
    final current = state;
    if (current is AuthAuthenticated) {
      emit(AuthAuthenticated(current.user.copyWith(mustChangePassword: false)));
    }
  }

  Future<void> logout() async {
    await _authRepository.logout();
    emit(const AuthUnauthenticated());
  }
}
