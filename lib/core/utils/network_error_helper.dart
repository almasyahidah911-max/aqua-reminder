import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Menerjemahkan berbagai error jaringan dan Supabase ke pesan Bahasa Indonesia.
class NetworkErrorHelper {
  const NetworkErrorHelper._();

  static const String offlineMessage =
      'Tidak ada koneksi internet, silakan coba lagi.';

  /// Mengecek apakah error berasal dari koneksi internet yang terputus/timeout.
  static bool isNetworkError(Object error) {
    if (error is SocketException || error is TimeoutException) {
      return true;
    }
    final text = error.toString().toLowerCase();
    return text.contains('socketexception') ||
        text.contains('failed host lookup') ||
        text.contains('network is unreachable') ||
        text.contains('connection refused') ||
        text.contains('connection reset') ||
        text.contains('clientexception') ||
        text.contains('timed out');
  }

  /// Mengubah error apapun menjadi pesan ramah dalam Bahasa Indonesia.
  static String toFriendlyMessage(Object error) {
    if (isNetworkError(error)) {
      return offlineMessage;
    }

    if (error is AuthException) {
      return _mapAuthError(error.message);
    }

    if (error is PostgrestException) {
      if (error.message.toLowerCase().contains('row-level security')) {
        return 'Akses data ditolak. Pastikan kamu sudah login dengan akun yang benar.';
      }
      return 'Gagal memproses data di server. Silakan coba lagi.';
    }

    if (error is FormatException) {
      return error.message;
    }

    return 'Terjadi kesalahan. Silakan coba lagi.';
  }

  static String _mapAuthError(String rawMessage) {
    final msg = rawMessage.toLowerCase();

    if (msg.contains('invalid login credentials')) {
      return 'Email atau password salah. Periksa kembali datamu.';
    }
    if (msg.contains('user already registered') ||
        msg.contains('already been registered')) {
      return 'Email ini sudah terdaftar. Silakan masuk menggunakan akunmu.';
    }
    if (msg.contains('email not confirmed')) {
      return 'Email belum dikonfirmasi. Cek kotak masuk atau matikan Confirm email di Supabase.';
    }
    if (msg.contains('password should be at least')) {
      return 'Password minimal harus terdiri dari 6 karakter.';
    }
    if (msg.contains('unable to validate email') ||
        msg.contains('invalid email')) {
      return 'Format alamat email tidak valid.';
    }
    if (msg.contains('rate limit') || msg.contains('too many requests')) {
      return 'Terlalu banyak percobaan. Tunggu beberapa saat lalu coba lagi.';
    }
    if (msg.contains('network') || msg.contains('socket')) {
      return offlineMessage;
    }

    return 'Gagal autentikasi: $rawMessage';
  }
}
