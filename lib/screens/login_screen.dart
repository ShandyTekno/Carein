import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_config.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/aurora_widgets.dart';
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
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isLoadingGoogle = true);
    try {
      final status = await AuthService.signInWithGoogle();
      if (status == GoogleAuthStatus.signedInGuest) {
        messenger.showSnackBar(const SnackBar(
          content: Text('Login Google belum aktif. Kamu masuk sebagai Tamu.'),
          behavior: SnackBarBehavior.floating,
        ));
      }
      if (!mounted) return;
      if (status == GoogleAuthStatus.signedInGuest) {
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
    final textSecondary = AppTheme.textSecondary(context);

    return Scaffold(
      backgroundColor: AppTheme.bgColor(context),
      body: AuroraBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    const CareinBrandRow(fontSize: 19),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Text(
                          'Analisis Kulit Wajah AI',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: textSecondary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.auto_awesome_rounded,
                          size: 15,
                          color: AppColors.metricOil,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const AuroraEditorialTitle(
                      prefix: 'Rawat',
                      italicFirst: 'Kulit',
                      italicSecond: 'Mulai Hari Ini',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Pindai 6 parameter dermatologis secara objektif dan dapatkan panduan rutinitas AM/PM aman untuk pemula.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        height: 1.5,
                        color: textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 22),
                    AuroraGlassCard(
                      padding: const EdgeInsets.all(20),
                      radius: 28,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          GoogleSignInButton(
                            label: 'Lanjutkan dengan Google',
                            isLoading: _isLoadingGoogle,
                            onPressed: _loginGoogle,
                          ),
                          const SizedBox(height: 16),
                          _buildOrDivider(),
                          const SizedBox(height: 16),
                          AppTextField(
                            controller: _email,
                            label: 'Alamat Email',
                            icon: Icons.mail_outline_rounded,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 12),
                          AppTextField(
                            controller: _password,
                            label: 'Kata Sandi',
                            icon: Icons.lock_outline_rounded,
                            isPassword: true,
                          ),
                          const SizedBox(height: 18),
                          AppButton(
                            label: 'Masuk Sekarang',
                            isLoading: _isLoadingEmail,
                            useGradient: true,
                            onPressed: _loginEmail,
                          ),
                          const SizedBox(height: 14),
                          Center(
                            child: Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'Belum punya akun? ',
                                  style: GoogleFonts.plusJakartaSans(
                                    color: textSecondary,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const RegisterScreen(),
                                    ),
                                  ),
                                  child: Text(
                                    'Daftar Akun Baru',
                                    style: GoogleFonts.plusJakartaSans(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                              ],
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
