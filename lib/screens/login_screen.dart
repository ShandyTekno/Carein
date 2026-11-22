import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_config.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/aiskin_logo.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/google_sign_in_button.dart';
import 'main_shell.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isLoadingEmail = false;
  bool _isLoadingGoogle = false;
  StreamSubscription<AuthState>? _authSub;

  @override
  void initState() {
    super.initState();
    // Dengarkan callback deep-link Google OAuth dari Supabase
    _authSub = SupabaseConfig.client?.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.signedIn && data.session != null) {
        AuthService.syncUserFromSupabase();
        if (mounted) _goToHome();
      }
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _goToHome() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainShell()),
      (route) => false,
    );
  }

  Future<void> _loginEmail() async {
    final email = _email.text.trim();
    final password = _password.text;

    // ── Validasi Sisi Input Form (Client-Side) ─────────────────────────────
    if (email.isEmpty || password.isEmpty) {
      _showSnack('Silakan masukkan email dan kata sandi Anda.');
      return;
    }

    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(email)) {
      _showSnack('Format email tidak valid (contoh: nama@email.com).');
      return;
    }

    if (password.length < 6) {
      _showSnack('Kata sandi minimal 6 karakter.');
      return;
    }

    // ── Validasi Sisi Server (Supabase Auth) ────────────────────────────────
    setState(() => _isLoadingEmail = true);
    try {
      await AuthService.signInWithEmail(email: email, password: password);
      if (!mounted) return;
      _goToHome();
    } catch (e) {
      if (!mounted) return;
      String message = 'Gagal masuk: $e';
      final text = e.toString().toLowerCase();

      if (text.contains('email not confirmed')) {
        message =
            'Email belum diverifikasi. Silakan periksa kotak masuk/spam email Anda, atau matikan "Confirm email" di Supabase Dashboard.';
      } else if (text.contains('invalid login credentials') ||
          text.contains('invalid_credentials')) {
        message = 'Email atau kata sandi salah. Silakan periksa kembali.';
      } else if (text.contains('user not found')) {
        message = 'Akun dengan email ini belum terdaftar. Silakan buat akun baru.';
      } else if (text.contains('network') || text.contains('failed host lookup')) {
        message = 'Gagal terhubung ke server Supabase. Periksa koneksi internet Anda.';
      }

      _showSnack(message);
    } finally {
      if (mounted) setState(() => _isLoadingEmail = false);
    }
  }

  Future<void> _loginGoogle() async {
    setState(() => _isLoadingGoogle = true);
    try {
      final status = await AuthService.signInWithGoogle();
      if (!mounted) return;
      if (status == GoogleAuthStatus.signedInDemo) {
        _goToHome();
      } else {
        _showSnack('Pilih akun Gmail Anda di browser untuk masuk...');
      }
    } catch (e) {
      if (!mounted) return;
      _showSnack('Gagal masuk dengan Google: $e');
    } finally {
      if (mounted) setState(() => _isLoadingGoogle = false);
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.nunito()),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textPrimary = AppTheme.textPrimary(context);
    final textSecondary = AppTheme.textSecondary(context);

    return Scaffold(
      backgroundColor: AppTheme.bgColor(context),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  // Logo in crisp elevated badge
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: AppTheme.elevatedShadow,
                      ),
                      child: const AiskinLogo(size: 76, showGlow: false),
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Title section
                  Text(
                    'Selamat Datang! 🌿',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: textPrimary,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Masuk untuk memantau kesehatan kulitmu',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(
                      fontSize: 14,
                      color: textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Clean elevated form card for sharp contrast
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: AppTheme.adaptiveCard(context, radius: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Google Sign In
                        GoogleSignInButton(
                          label: 'Lanjutkan dengan Google',
                          isLoading: _isLoadingGoogle,
                          onPressed: _loginGoogle,
                        ),
                        const SizedBox(height: 18),

                        _buildOrDivider(),
                        const SizedBox(height: 18),

                        // Email field
                        AppTextField(
                          controller: _email,
                          label: 'Alamat Email',
                          icon: Icons.mail_outline_rounded,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 12),

                        // Password field
                        AppTextField(
                          controller: _password,
                          label: 'Kata Sandi',
                          icon: Icons.lock_outline_rounded,
                          isPassword: true,
                        ),
                        const SizedBox(height: 20),

                        // Login button
                        AppButton(
                          label: 'Masuk',
                          isLoading: _isLoadingEmail,
                          useGradient: true,
                          onPressed: _loginEmail,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Register link
                  Center(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Belum punya akun? ',
                          style: GoogleFonts.nunito(
                            color: textSecondary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const RegisterScreen(),
                            ),
                          ),
                          child: Text(
                            'Daftar Sekarang',
                            style: GoogleFonts.nunito(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOrDivider() {
    return Row(
      children: [
        const Expanded(child: Divider(color: AppColors.border, thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            'atau',
            style: GoogleFonts.nunito(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.lightGrey,
            ),
          ),
        ),
        const Expanded(child: Divider(color: AppColors.border, thickness: 1)),
      ],
    );
  }
}
