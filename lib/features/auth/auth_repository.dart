import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Data pengguna terautentikasi yang terlepas dari detail SDK Supabase.
@immutable
class AppAuthUser {
  const AppAuthUser({
    required this.id,
    required this.email,
    this.displayName,
  });

  final String id;
  final String email;
  final String? displayName;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppAuthUser &&
        other.id == id &&
        other.email == email &&
        other.displayName == displayName;
  }

  @override
  int get hashCode => Object.hash(id, email, displayName);
}

/// Hasil proses registrasi pengguna baru.
@immutable
class AuthSignUpResult {
  const AuthSignUpResult({
    required this.user,
    required this.needsEmailVerification,
  });

  final AppAuthUser? user;
  final bool needsEmailVerification;
}

/// Error autentikasi dengan pesan yang siap ditampilkan ke pengguna.
class AuthFailure implements Exception {
  const AuthFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => 'AuthFailure(message: $message, code: $code)';
}

/// Kontrak operasi autentikasi agar UI dan provider dapat diuji tanpa Supabase nyata.
abstract interface class AuthRepository {
  AppAuthUser? get currentUser;

  Stream<AppAuthUser?> authStateChanges();

  Future<AppAuthUser> signInWithPassword({
    required String email,
    required String password,
  });

  Future<AuthSignUpResult> signUpWithPassword({
    required String email,
    required String password,
    String? displayName,
  });

  Future<void> signOut();
}

/// Implementasi [AuthRepository] menggunakan [SupabaseClient].
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  @override
  AppAuthUser? get currentUser => _mapUser(_client.auth.currentUser);

  @override
  Stream<AppAuthUser?> authStateChanges() {
    return _client.auth.onAuthStateChange
        .map((authState) => _mapUser(authState.session?.user))
        .handleError((Object error, StackTrace stackTrace) {
      throw mapAuthException(error);
    });
  }

  @override
  Future<AppAuthUser> signInWithPassword({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final mapped = _mapUser(response.user);
      if (response.session == null || mapped == null) {
        throw const AuthFailure(
          'Sesi masuk tidak terbentuk. Silakan coba lagi.',
        );
      }
      return mapped;
    } catch (error) {
      throw mapAuthException(error);
    }
  }

  @override
  Future<AuthSignUpResult> signUpWithPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final trimmedName = displayName?.trim() ?? '';
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: trimmedName.isEmpty ? null : {'display_name': trimmedName},
      );
      return AuthSignUpResult(
        user: _mapUser(response.user),
        needsEmailVerification: response.session == null,
      );
    } catch (error) {
      throw mapAuthException(error);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (error) {
      throw mapAuthException(error);
    }
  }

  AppAuthUser? _mapUser(User? user) {
    if (user == null) return null;
    final rawName = user.userMetadata?['display_name']?.toString().trim();
    return AppAuthUser(
      id: user.id,
      email: user.email ?? '',
      displayName: (rawName == null || rawName.isEmpty) ? null : rawName,
    );
  }
}

/// Menerjemahkan exception dari Supabase Auth / jaringan menjadi [AuthFailure]
/// berbahasa Indonesia yang ramah pengguna.
AuthFailure mapAuthException(Object error) {
  if (error is AuthFailure) return error;

  if (error is AuthRetryableFetchException || error is SocketException) {
    return const AuthFailure(
      'Gagal terhubung ke server. Periksa koneksi internet Anda.',
      code: 'network_error',
    );
  }

  if (error is AuthWeakPasswordException) {
    return AuthFailure(
      'Kata sandi terlalu lemah. Gunakan minimal 6 karakter yang lebih aman.',
      code: error.code,
    );
  }

  if (error is AuthSessionMissingException) {
    return AuthFailure(
      'Sesi pengguna tidak ditemukan atau sudah berakhir.',
      code: error.code,
    );
  }

  if (error is AuthException) {
    final code = error.code;
    final messageLower = error.message.toLowerCase();

    if (code == 'invalid_credentials' ||
        messageLower.contains('invalid login credentials')) {
      return AuthFailure('Email atau kata sandi salah.', code: code);
    }
    if (code == 'email_not_confirmed' ||
        messageLower.contains('email not confirmed')) {
      return AuthFailure(
        'Email belum diverifikasi. Periksa kotak masuk email Anda terlebih dahulu.',
        code: code,
      );
    }
    if (code == 'user_already_exists' ||
        code == 'email_exists' ||
        messageLower.contains('already registered')) {
      return AuthFailure(
        'Email ini sudah terdaftar. Silakan masuk dengan akun tersebut.',
        code: code,
      );
    }
    if (code == 'weak_password') {
      return AuthFailure(
        'Kata sandi terlalu lemah. Gunakan minimal 6 karakter.',
        code: code,
      );
    }
    if (code == 'validation_failed') {
      return AuthFailure(
        'Format email atau kata sandi tidak valid.',
        code: code,
      );
    }
    if (code == 'over_email_send_rate_limit' ||
        code == 'over_request_rate_limit') {
      return AuthFailure(
        'Terlalu banyak percobaan. Tunggu beberapa saat lalu coba lagi.',
        code: code,
      );
    }
    if (code == 'signup_disabled' || code == 'email_provider_disabled') {
      return AuthFailure(
        'Pendaftaran atau login email sedang dinonaktifkan pada server.',
        code: code,
      );
    }
    if (code == 'user_banned') {
      return AuthFailure(
        'Akun ini sedang dinonaktifkan. Hubungi pengelola project.',
        code: code,
      );
    }
    if (code == 'request_timeout') {
      return AuthFailure(
        'Permintaan ke server habis waktu. Silakan coba lagi.',
        code: code,
      );
    }

    return AuthFailure(
      'Terjadi kendala autentikasi. Silakan periksa data dan coba lagi.',
      code: code,
    );
  }

  if (error is TimeoutException) {
    return const AuthFailure(
      'Koneksi ke server habis waktu. Silakan coba lagi.',
      code: 'timeout',
    );
  }

  return const AuthFailure(
    'Terjadi kesalahan yang tidak terduga. Silakan coba lagi.',
  );
}
