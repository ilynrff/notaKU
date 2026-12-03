import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';

/// Provider [SupabaseClient]. Dalam pengujian tanpa Supabase aktif,
/// cukup override [authRepositoryProvider] atau [authStateProvider].
final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);

/// Provider abstraksi [AuthRepository].
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(ref.watch(supabaseClientProvider)),
);

/// Stream status pengguna terautentikasi saat ini (`null` jika belum login).
final authStateProvider = StreamProvider<AppAuthUser?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);

/// Snapshot pengguna aktif dari [authStateProvider] tanpa menyentuh
/// [SupabaseClient] secara langsung.
final currentUserProvider = Provider<AppAuthUser?>(
  (ref) => ref.watch(authStateProvider).asData?.value,
);

/// State aksi autentikasi (login, registrasi, logout) untuk UI.
@immutable
class AuthActionState {
  const AuthActionState({
    this.isLoading = false,
    this.errorMessage,
    this.infoMessage,
  });

  const AuthActionState.idle() : this();

  final bool isLoading;
  final String? errorMessage;
  final String? infoMessage;

  AuthActionState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    String? infoMessage,
    bool clearInfo = false,
  }) {
    return AuthActionState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
    );
  }
}

/// Controller Riverpod 3.x untuk mengelola aksi autentikasi secara aman.
class AuthController extends Notifier<AuthActionState> {
  @override
  AuthActionState build() => const AuthActionState.idle();

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    state = const AuthActionState(isLoading: true);
    try {
      await ref.read(authRepositoryProvider).signInWithPassword(
            email: email,
            password: password,
          );
      if (!ref.mounted) return false;
      state = const AuthActionState.idle();
      return true;
    } on AuthFailure catch (failure) {
      if (!ref.mounted) return false;
      state = AuthActionState(errorMessage: failure.message);
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      state = const AuthActionState(
        errorMessage: 'Gagal masuk. Silakan coba lagi.',
      );
      return false;
    }
  }

  Future<AuthSignUpResult?> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    state = const AuthActionState(isLoading: true);
    try {
      final result = await ref.read(authRepositoryProvider).signUpWithPassword(
            email: email,
            password: password,
            displayName: displayName,
          );
      if (!ref.mounted) return null;
      state = AuthActionState(
        infoMessage: result.needsEmailVerification
            ? 'Pendaftaran berhasil. Silakan periksa email Anda untuk verifikasi sebelum masuk.'
            : null,
      );
      return result;
    } on AuthFailure catch (failure) {
      if (!ref.mounted) return null;
      state = AuthActionState(errorMessage: failure.message);
      return null;
    } catch (_) {
      if (!ref.mounted) return null;
      state = const AuthActionState(
        errorMessage: 'Gagal mendaftar. Silakan coba lagi.',
      );
      return null;
    }
  }

  Future<bool> signOut() async {
    state = const AuthActionState(isLoading: true);
    try {
      await ref.read(authRepositoryProvider).signOut();
      if (!ref.mounted) return false;
      state = const AuthActionState.idle();
      return true;
    } on AuthFailure catch (failure) {
      if (!ref.mounted) return false;
      state = AuthActionState(errorMessage: failure.message);
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      state = const AuthActionState(
        errorMessage: 'Gagal keluar dari akun. Silakan coba lagi.',
      );
      return false;
    }
  }

  void clearFeedback() {
    if (state.errorMessage == null && state.infoMessage == null) return;
    state = state.copyWith(clearError: true, clearInfo: true);
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthActionState>(AuthController.new);
