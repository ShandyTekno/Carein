import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_config.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/aurora_widgets.dart';
import '../widgets/google_sign_in_button.dart';
import 'main_shell.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _isLoading = false;
  bool _isLoadingGoogle = false;
  StreamSubscription<AuthState>? _authSub;

  @override
  void initState() {
    super.initState();
    _authSub = SupabaseConfig.client?.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.signedIn && data.session != null) {
        AuthService.syncUserFromSupabase();
        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const MainShell()),
            (route) => false,
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _register() async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    final password = _password.text;
    final confirm = _confirm.text;

    // ── Validasi Sisi Input Form (Client-Side) ─────────────────────────────
    if (name.isEmpty || email.isEmpty || password.isEmpty || confirm.isEmpty) {
      _showMessage('Silakan lengkapi semua kolom pendaftaran.');
      return;
    }

    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(email)) {
      _showMessage('Format email tidak valid (contoh: nama@email.com).');
      return;
    }

    if (password.length < 6) {
      _showMessage('Kata sandi minimal harus 6 karakter.');
      return;
    }

    if (password != confirm) {
      _showMessage('Konfirmasi kata sandi tidak cocok.');
      return;
    }

    // ── Validasi Sisi Server (Supabase Auth) ────────────────────────────────
    setState(() => _isLoading = true);
    try {
      final hasActiveSession = await AuthService.signUpWithEmail(
        name: name,
        email: email,
        password: password,
      );
      if (!mounted) return;

      if (hasActiveSession) {
        _showMessage('Akun berhasil dibuat dan tervalidasi! ✅');
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const MainShell()),
          (route) => false,
        );
      } else {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                const Icon(Icons.mark_email_unread_rounded, color: AppColors.primary),
                const SizedBox(width: 8),
                const Text('Verifikasi Email Diperlukan'),
              ],
            ),
            content: const Text(
              'Pendaftaran akun di Supabase berhasil!\n\n'
              'Link verifikasi telah dikirimkan ke email Anda. Silakan buka kotak masuk email untuk memverifikasi akun sebelum login.\n\n'
              '💡 Tips: Anda juga dapat mematikan opsi "Confirm email" di Supabase Dashboard (Auth > Providers > Email) jika ingin login tanpa verifikasi email.',
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                child: const Text('OK, Kembali ke Login'),
              ),
            ],
          ),
        );
        if (!mounted) return;
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (!mounted) return;
      final rawErr = e.toString().toLowerCase();
      String friendlyMessage = 'Gagal mendaftar: $e';

      if (rawErr.contains('user already registered') || rawErr.contains('already exists')) {
        friendlyMessage = 'Email ini sudah terdaftar. Silakan langsung masuk ke akun Anda.';
      } else if (rawErr.contains('password') && rawErr.contains('least 6')) {
        friendlyMessage = 'Kata sandi minimal harus 6 karakter.';
      } else if (rawErr.contains('invalid email') || rawErr.contains('email_address_invalid')) {
        friendlyMessage = 'Alamat email tidak valid menurut server Supabase.';
      } else if (rawErr.contains('network') || rawErr.contains('socket') || rawErr.contains('failed host lookup')) {
        friendlyMessage = 'Tidak dapat terhubung ke internet atau server Supabase.';
      }

      _showMessage(friendlyMessage);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signUpWithGoogle() async {
    setState(() => _isLoadingGoogle = true);
    try {
      final status = await AuthService.signInWithGoogle();
      if (!mounted) return;
      if (status == GoogleAuthStatus.signedInGuest) {
        _showMessage('Login Google belum aktif. Kamu masuk sebagai Tamu.');
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const MainShell()),
          (route) => false,
        );
      } else {
        _showMessage('Pilih akun Gmail Anda di browser untuk melanjutkan...');
      }
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal mendaftar dengan Google: $e');
    } finally {
      if (mounted) setState(() => _isLoadingGoogle = false);
    }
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
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GlassCircleButton(
                          icon: Icons.arrow_back_ios_new_rounded,
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        const CareinBrandRow(fontSize: 17, logoSize: 30),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const AuroraEditorialTitle(
                      prefix: 'Buat',
                      italicFirst: 'Akun Baru',
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Mulai lacak kesehatan kulit wajah Anda bersama AI Carein',
                      style: TextStyle(
                        fontSize: 13,
                        color: textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 20),
                    AuroraGlassCard(
                      padding: const EdgeInsets.all(20),
                      radius: 28,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          GoogleSignInButton(
                            label: 'Daftar dengan Google',
                            isLoading: _isLoadingGoogle,
                            onPressed: _signUpWithGoogle,
                          ),
                          const SizedBox(height: 16),
                          _buildOrDivider(),
                          const SizedBox(height: 16),
                          AppTextField(
                            controller: _name,
                            label: 'Nama Lengkap',
                            icon: Icons.person_outline_rounded,
                          ),
                          const SizedBox(height: 12),
                          AppTextField(
                            controller: _email,
                            label: 'Alamat Email',
                            icon: Icons.mail_outline_rounded,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 12),
                          AppTextField(
                            controller: _password,
                            label: 'Kata Sandi (min. 6 karakter)',
                            icon: Icons.lock_outline_rounded,
                            isPassword: true,
                          ),
                          const SizedBox(height: 12),
                          AppTextField(
                            controller: _confirm,
                            label: 'Konfirmasi Kata Sandi',
                            icon: Icons.lock_reset_rounded,
                            isPassword: true,
                          ),
                          const SizedBox(height: 20),
                          AppButton(
                            label: 'Buat Akun Sekarang',
                            isLoading: _isLoading,
                            useGradient: true,
                            onPressed: _register,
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
    return const Row(
      children: [
        Expanded(child: Divider(color: AppColors.border, thickness: 1)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            'ATAU',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.lightGrey,
              letterSpacing: 0.5,
            ),
          ),
        ),
        Expanded(child: Divider(color: AppColors.border, thickness: 1)),
      ],
    );
  }
}
