/// Konfigurasi koneksi aplikasi Flutter ke proyek Supabase.
///
/// Nilai [supabaseUrl] dan [supabaseAnonKey] disuntikkan saat build
/// menggunakan `--dart-define` (misalnya melalui GitHub Secrets di GitHub Actions),
/// sehingga tidak perlu menaruh kunci langsung di dalam kode repository.
///
/// PENTING: Gunakan hanya **Project URL** dan **Publishable / Anon Key**.
/// JANGAN pernah memasukkan `service_role` atau `secret` key ke dalam aplikasi ini.
class SupabaseConfig {
  const SupabaseConfig._();

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  /// Mengembalikan `true` jika URL dan Anon/Publishable Key sudah diisi saat build.
  static bool get isConfigured =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;
}
