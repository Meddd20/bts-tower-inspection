import 'package:bts_tower_inspection/core/network/api_client.dart';
import 'package:bts_tower_inspection/core/providers/core_providers.dart';
import 'package:bts_tower_inspection/features/auth/data/auth_repository.dart';
import 'package:bts_tower_inspection/features/auth/data/auth_service.dart';
import 'package:bts_tower_inspection/features/auth/data/models/auth_user.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(ref.watch(dioProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(authServiceProvider), ref.watch(secureStorageProvider));
});

class AuthState {
  final bool isInitializing;
  final bool isLoading;
  final AuthUser? user;
  final String? error;
  const AuthState({
    this.isInitializing = true,
    this.isLoading = false,
    this.user,
    this.error,
  });

  bool get isLoggedIn => user != null;

  AuthState copyWith({
    bool? isInitializing,
    bool? isLoading,
    AuthUser? user,
    String? error,
    bool clearUser = false,
    bool clearError = false,
  }) {
    return AuthState(
      isInitializing: isInitializing ?? this.isInitializing,
      isLoading: isLoading ?? this.isLoading,
      user: clearUser ? null : user ?? this.user,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    _checkAuth();
    return const AuthState(isLoading: true);
  }

  Future<void> _checkAuth() async {
    try {
      final repo = ref.read(authRepositoryProvider);
      final isLoggedIn = await repo.isLoggedIn();

      if (isLoggedIn) {
        final user = await repo.getCurrentUser();
        state = state.copyWith(isInitializing: false, isLoading: false, user: user);
      } else {
        state = state.copyWith(isInitializing: false, isLoading: false, clearUser: true);
      }
    } catch (_) {
      state = state.copyWith(isInitializing: false, isLoading: false, clearUser: true);
    }
  }

  Future<void> login(String email, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final user = await ref.read(authRepositoryProvider).login(email, password);
      state = state.copyWith(isLoading: false, user: user);
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, error: e.message);
    }
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true);

    await ref.read(authRepositoryProvider).logout();

    state = state.copyWith(
      isLoading: false,
      clearUser: true,
      clearError: true,
    );
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
