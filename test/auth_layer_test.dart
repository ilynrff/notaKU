import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthApiException, AuthRetryableFetchException, AuthWeakPasswordException;

import 'package:notaku/core/supabase_config.dart';
import 'package:notaku/features/auth/auth_providers.dart';
import 'package:notaku/features/auth/auth_repository.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository();

  final _controller = StreamController<AppAuthUser?>.broadcast();
  AppAuthUser? _currentUser;
  AuthFailure? nextFailure;
  bool requireEmailVerificationOnSignUp = false;

  @override
  AppAuthUser? get currentUser => _currentUser;

  @override
  Stream<AppAuthUser?> authStateChanges() {
    return Stream<AppAuthUser?>.multi((controller) {
      controller.add(_currentUser);
      final sub = _controller.stream.listen(
        controller.add,
        onError: controller.addError,
      );
      controller.onCancel = sub.cancel;
    });
  }

  @override
  Future<AppAuthUser> signInWithPassword({
    required String email,
    required String password,
  }) async {
    if (nextFailure != null) {
      throw nextFailure!;
    }
    final user = AppAuthUser(id: 'user-1', email: email, displayName: 'Budi');
    _currentUser = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<AuthSignUpResult> signUpWithPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    if (nextFailure != null) {
      throw nextFailure!;
    }
    final user = AppAuthUser(
      id: 'user-2',
      email: email,
      displayName: displayName,
    );
    if (!requireEmailVerificationOnSignUp) {
      _currentUser = user;
      _controller.add(user);
    }
    return AuthSignUpResult(
      user: user,
      needsEmailVerification: requireEmailVerificationOnSignUp,
    );
  }

  @override
  Future<void> signOut() async {
    if (nextFailure != null) {
      throw nextFailure!;
    }
    _currentUser = null;
    _controller.add(null);
  }

  Future<void> dispose() => _controller.close();
}

void main() {
  test('SupabaseConfig melaporkan konfigurasi kosong jika tanpa dart-define', () {
    expect(SupabaseConfig.isConfigured, isFalse);
    expect(SupabaseConfig.validationError, isNotNull);
  });

  test('mapAuthException menerjemahkan error Supabase menjadi pesan ramah', () {
    expect(
      mapAuthException(AuthRetryableFetchException()).message,
      contains('koneksi internet'),
    );
    expect(
      mapAuthException(
        const AuthApiException(
          'Invalid login credentials',
          code: 'invalid_credentials',
        ),
      ).message,
      'Email atau kata sandi salah.',
    );
    expect(
      mapAuthException(
        const AuthApiException(
          'Email not confirmed',
          code: 'email_not_confirmed',
        ),
      ).message,
      contains('Email belum diverifikasi'),
    );
    expect(
      mapAuthException(
        AuthWeakPasswordException(
          message: 'Weak',
          statusCode: '422',
          reasons: const ['length'],
        ),
      ).message,
      contains('Kata sandi terlalu lemah'),
    );
    expect(
      mapAuthException(Exception('unknown')).message,
      contains('tidak terduga'),
    );
  });

  test('AuthController dan authStateProvider bekerja lewat override tanpa Supabase', () async {
    final fakeRepo = _FakeAuthRepository();
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(fakeRepo),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await fakeRepo.dispose();
    });

    // Pertahankan listener aktif pada authStateProvider sebagaimana widget UI.
    final authSub = container.listen(authStateProvider, (_, _) {});
    addTearDown(authSub.close);

    // Tunggu emisi awal null.
    await container.read(authStateProvider.future);
    expect(container.read(currentUserProvider), isNull);

    // Sign in berhasil memperbarui authStateProvider & currentUserProvider.
    final ok = await container
        .read(authControllerProvider.notifier)
        .signIn(email: 'budi@notaku.app', password: 'secret123');
    expect(ok, isTrue);
    expect(container.read(authControllerProvider).isLoading, isFalse);
    expect(container.read(authControllerProvider).errorMessage, isNull);

    await pumpEventQueue();
    expect(container.read(currentUserProvider)?.email, 'budi@notaku.app');
    expect(container.read(currentUserProvider)?.displayName, 'Budi');

    // Sign out menghapus sesi.
    final signedOut = await container.read(authControllerProvider.notifier).signOut();
    expect(signedOut, isTrue);
    await pumpEventQueue();
    expect(container.read(currentUserProvider), isNull);

    // Sign up saat verifikasi email aktif menampilkan infoMessage.
    fakeRepo.requireEmailVerificationOnSignUp = true;
    final signUpResult = await container
        .read(authControllerProvider.notifier)
        .signUp(
          email: 'baru@notaku.app',
          password: 'secret123',
          displayName: 'Toko Baru',
        );
    expect(signUpResult?.needsEmailVerification, isTrue);
    expect(
      container.read(authControllerProvider).infoMessage,
      contains('verifikasi'),
    );

    // Error saat sign in disimpan di errorMessage.
    fakeRepo.nextFailure = const AuthFailure('Email atau kata sandi salah.');
    final failed = await container
        .read(authControllerProvider.notifier)
        .signIn(email: 'salah@notaku.app', password: 'wrong');
    expect(failed, isFalse);
    expect(
      container.read(authControllerProvider).errorMessage,
      'Email atau kata sandi salah.',
    );
  });
}
