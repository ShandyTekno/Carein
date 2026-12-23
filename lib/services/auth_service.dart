import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_config.dart';
import 'analysis_service.dart';

/// Hasil proses login Google OAuth
enum GoogleAuthStatus {
  /// Browser OAuth Google berhasil dibuka, menunggu redirect callback ke aplikasi
  oauthBrowserLaunched,
  /// Google Provider belum diaktifkan di Supabase, pengguna masuk sebagai Tamu
  signedInGuest,
}

class AuthService {
  AuthService._();

  static final ValueNotifier<String> userNameNotifier =
      ValueNotifier<String>('Tamu');
  static final ValueNotifier<String> userEmailNotifier =
      ValueNotifier<String>('');
  static final ValueNotifier<String?> userAvatarNotifier =
      ValueNotifier<String?>(null);

  static String get userName => userNameNotifier.value;
  static String get userEmail => userEmailNotifier.value;
  static String? get avatarUrl => userAvatarNotifier.value;

  /// Memeriksa apakah Google OAuth sudah diaktifkan di Supabase Dashboard
  static Future<bool> isGoogleOAuthEnabled() async {
    final client = SupabaseConfig.client;
    if (client == null) return false;
    try {
      final res = await http.get(
        Uri.parse('${SupabaseConfig.supabaseUrl}/auth/v1/authorize?provider=google'),
        headers: {'apikey': SupabaseConfig.supabaseAnonKey},
      ).timeout(const Duration(seconds: 3));

      if (res.statusCode == 400 && res.body.contains('provider is not enabled')) {
        return false;
      }
      return res.statusCode == 200 || res.statusCode == 302;
    } catch (_) {
      return false;
    }
  }

  /// Inisialisasi AuthService dan listener perubahan status autentikasi Supabase
  static void initialize() {
    final client = SupabaseConfig.client;
    if (client == null) return;

    syncUserFromSupabase();

    client.auth.onAuthStateChange.listen((data) {
      syncUserFromSupabase();
    });
  }

  /// Sinkronisasi info pengguna saat ini dari Supabase Auth secara dinamis
  static void syncUserFromSupabase() {
    final client = SupabaseConfig.client;
    if (client == null) return;

    final user = client.auth.currentUser;
    if (user != null) {
      if (user.isAnonymous) {
        userNameNotifier.value = 'Tamu';
        userEmailNotifier.value = '';
        userAvatarNotifier.value = null;
        return;
      }

      final meta = user.userMetadata ?? {};
      String name = meta['full_name'] as String? ?? meta['name'] as String? ?? '';
      
      // Jika full_name belum ada di metadata, ekstrak dari prefix email dan rapikan
      if (name.trim().isEmpty && user.email != null && user.email!.isNotEmpty) {
        final prefix = user.email!.split('@').first;
        if (prefix.isNotEmpty) {
          name = prefix[0].toUpperCase() + prefix.substring(1);
        }
      }

      if (name.trim().isEmpty) name = 'Pengguna';

      final email = user.email ?? '';
      final avatar = meta['avatar_url'] ?? meta['picture'];

      userNameNotifier.value = name;
      userEmailNotifier.value = email;
      userAvatarNotifier.value = avatar?.toString();
    } else {
      userNameNotifier.value = 'Pengguna';
      userEmailNotifier.value = '';
      userAvatarNotifier.value = null;
    }
  }

  /// Login / Registrasi Otomatis lewat Gmail (Google OAuth Supabase)
  static Future<GoogleAuthStatus> signInWithGoogle() async {
    final client = SupabaseConfig.client;

    if (client != null) {
      final isConfiguredInSupabase = await isGoogleOAuthEnabled();
      if (isConfiguredInSupabase) {
        try {
          await client.auth.signInWithOAuth(
            OAuthProvider.google,
            redirectTo: kIsWeb ? null : 'io.supabase.carein://login-callback/',
            authScreenLaunchMode: LaunchMode.externalApplication,
          );
          return GoogleAuthStatus.oauthBrowserLaunched;
        } catch (e) {
          debugPrint('[AuthService] Error signInWithGoogle: $e');
          rethrow;
        }
      } else {
        debugPrint(
            '[AuthService] Google OAuth belum diaktifkan di Supabase Dashboard. Masuk sebagai Tamu.');
      }
    }

    // Masuk sebagai Tamu jika Provider Google belum di-enable di Supabase
    userNameNotifier.value = 'Tamu';
    userEmailNotifier.value = '';
    userAvatarNotifier.value = null;

    if (client != null && client.auth.currentUser == null) {
      try {
        await client.auth.signInAnonymously();
      } catch (e) {
        debugPrint('[AuthService] Info anonymous login: $e');
      }
    }

    return GoogleAuthStatus.signedInGuest;
  }

  /// Login Manual via Email & Password
  static Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final client = SupabaseConfig.client;

    if (client != null) {
      try {
        final response = await client.auth.signInWithPassword(
          email: email.trim(),
          password: password,
        );
        if (response.user != null) {
          syncUserFromSupabase();
          return true;
        }
      } catch (e) {
        debugPrint('Error signInWithEmail: $e');
        rethrow;
      }
    }

    // Simulasi jika Supabase credentials belum diisi
    final prefix = email.trim().split('@').first;
    final formattedName = prefix.isNotEmpty ? prefix[0].toUpperCase() + prefix.substring(1) : 'Pengguna';
    userNameNotifier.value = formattedName;
    userEmailNotifier.value = email.trim();
    return true;
  }

  /// Registrasi Manual via Email & Password
  static Future<bool> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final client = SupabaseConfig.client;

    if (client != null) {
      try {
        final response = await client.auth.signUp(
          email: email.trim(),
          password: password,
          data: {'full_name': name.trim()},
        );
        if (response.user != null) {
          syncUserFromSupabase();
          return response.session != null;
        }
      } catch (e) {
        debugPrint('Error signUpWithEmail: $e');
        rethrow;
      }
    }

    userNameNotifier.value = name.trim();
    userEmailNotifier.value = email.trim();
    return true;
  }

  /// Logout Akun dan Reset Sesi
  static Future<void> signOut() async {
    final client = SupabaseConfig.client;

    // Dijalankan sebelum sesi berakhir karena riwayat lokal disimpan per akun
    await AnalysisService.endSession();

    if (client != null) {
      try {
        await client.auth.signOut();
      } catch (e) {
        debugPrint('Error signOut: $e');
      }
    }

    // Reset info pengguna kembali ke Tamu
    userNameNotifier.value = 'Pengguna';
    userEmailNotifier.value = '';
    userAvatarNotifier.value = null;
  }
}
