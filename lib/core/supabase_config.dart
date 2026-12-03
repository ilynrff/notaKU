/// Konfigurasi koneksi Supabase yang dibaca saat kompilasi dari
/// `--dart-define` atau `--dart-define-from-file`.
///
/// Hanya gunakan `SUPABASE_URL` dan `SUPABASE_ANON_KEY` (atau publishable key).
/// Jangan pernah menyimpan `service_role` key atau password database di aplikasi.
class SupabaseConfig {
  const SupabaseConfig._();

  static const String _rawUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _rawAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static String get url => _rawUrl.trim();
  static String get anonKey => _rawAnonKey.trim();

  /// Mengembalikan `true` jika URL valid (http/https) dan anon key terisi.
  static bool get isConfigured => validationError == null;

  /// Mengembalikan pesan error dalam bahasa Indonesia jika konfigurasi belum lengkap
  /// atau tidak valid, atau `null` jika sudah siap digunakan.
  static String? get validationError {
    final trimmedUrl = url;
    final trimmedKey = anonKey;

    if (trimmedUrl.isEmpty || trimmedKey.isEmpty) {
      return 'Konfigurasi SUPABASE_URL atau SUPABASE_ANON_KEY belum diisi. '
          'Jalankan aplikasi dengan --dart-define-from-file=env/supabase.dev.json.';
    }

    if (trimmedUrl.contains('YOUR_PROJECT_ID') ||
        trimmedKey.contains('YOUR_SUPABASE_ANON')) {
      return 'Konfigurasi Supabase masih berisi nilai placeholder contoh. '
          'Ganti dengan URL dan anon/publishable key project Supabase Anda.';
    }

    if (trimmedKey.startsWith('sb_secret_')) {
      return 'Kunci rahasia (sb_secret_) tidak boleh digunakan di aplikasi. '
          'Gunakan SUPABASE_ANON_KEY atau publishable key.';
    }

    final uri = Uri.tryParse(trimmedUrl);
    final hasValidScheme =
        uri != null && (uri.scheme == 'https' || uri.scheme == 'http');
    if (!hasValidScheme || uri.host.isEmpty) {
      return 'Format SUPABASE_URL tidak valid. Contoh yang benar: '
          'https://xxxx.supabase.co';
    }

    return null;
  }
}
