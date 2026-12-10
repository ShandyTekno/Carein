import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import '../widgets/aurora_widgets.dart';
import '../widgets/carein_logo.dart';
import 'login_screen.dart';

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.badge,
    required this.prefix,
    required this.italicFirst,
    required this.italicSecond,
    required this.description,
    required this.highlights,
    required this.icon,
    required this.accentColor,
    this.showBrandLogo = false,
  });

  final String badge;
  final String prefix;
  final String italicFirst;
  final String italicSecond;
  final String description;
  final List<String> highlights;
  final IconData icon;
  final Color accentColor;
  final bool showBrandLogo;
}

/// Layar pengenalan (Onboarding) bergaya Aurora Glassmorphism yang tampil
/// sebelum halaman Login agar pengguna & pengunjung Expo langsung memahami
/// fungsi utama aplikasi Carein.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageCtrl = PageController();
  int _currentPage = 0;

  static const _slides = <_OnboardingSlide>[
    _OnboardingSlide(
      badge: 'AI Face Mesh · 468 Titik',
      prefix: 'Pindai',
      italicFirst: 'Wajahmu',
      italicSecond: 'Secara Objektif',
      description:
          'Carein memetakan 468 titik wajah secara real-time untuk menganalisis 6 parameter kulit: Jerawat, Minyak, Hidrasi, Noda Gelap, Kemerahan, dan Tekstur.',
      highlights: [
        'Deteksi AI real-time & akurat',
        'Auto Retina Flash di tempat redup',
        'Hasil analisis dalam hitungan detik',
      ],
      icon: Icons.center_focus_strong_rounded,
      accentColor: Color(0xFF6F8BF7),
      showBrandLogo: true,
    ),
    _OnboardingSlide(
      badge: 'Kurasi Skincare & AM/PM',
      prefix: 'Rutinitas',
      italicFirst: 'Personal',
      italicSecond: 'Anti Salah Urutan',
      description:
          'Dapatkan rekomendasi produk aman untuk pemula lengkap dengan jadwal rutinitas Pagi (AM) & Malam (PM) serta pengingat notifikasi harian otomatis.',
      highlights: [
        'Checklist harian otomatis reset tiap hari',
        'Tambah produk pribadimu sendiri',
        'Pengingat rutin pagi, sunscreen & malam',
      ],
      icon: Icons.wb_sunny_outlined,
      accentColor: Color(0xFF8F80DD),
    ),
    _OnboardingSlide(
      badge: 'Progres & Privasi Terjaga',
      prefix: 'Pantau',
      italicFirst: 'Perubahan',
      italicSecond: 'Kulitmu',
      description:
          'Lihat grafik tren kesehatan kulit dari waktu ke waktu. Kamu bebas memilih menyimpan foto riwayat di Cloud Supabase atau Lokal HP Saja.',
      highlights: [
        'Grafik tren skor kesehatan kulit',
        'Pilihan privasi Cloud atau Lokal HP',
        'Skrining edukatif non-medis yang aman',
      ],
      icon: Icons.shield_outlined,
      accentColor: Color(0xFF2E8E7E),
    ),
  ];

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _goToLogin() {
    ThemeController.triggerHaptic();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, __, ___) => const LoginScreen(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  void _next() {
    ThemeController.triggerHaptic();
    if (_currentPage < _slides.length - 1) {
      _pageCtrl.nextPage(
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
      );
    } else {
      _goToLogin();
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    final isLast = _currentPage == _slides.length - 1;
    final palette = ThemeController.palette;

    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
                child: Column(
                  children: [
                    // Top Bar: Brand + Skip Button
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const CareinBrandRow(fontSize: 18, logoSize: 32),
                        TextButton(
                          onPressed: _goToLogin,
                          child: Text(
                            'Lewati',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Slides PageView
                    Expanded(
                      child: PageView.builder(
                        controller: _pageCtrl,
                        itemCount: _slides.length,
                        onPageChanged: (i) => setState(() => _currentPage = i),
                        itemBuilder: (context, i) {
                          final slide = _slides[i];
                          return SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Visual Hero Glass Card
                                AuroraGlassCard(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 28,
                                  ),
                                  radius: 28,
                                  child: Center(
                                    child: Column(
                                      children: [
                                        if (slide.showBrandLogo)
                                          Container(
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Colors.white
                                                  .withValues(alpha: 0.92),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: const Color(0xFFF472B6)
                                                      .withValues(alpha: 0.25),
                                                  blurRadius: 26,
                                                  offset: const Offset(0, 10),
                                                ),
                                              ],
                                            ),
                                            child: const CareinLogo(
                                              size: 92,
                                              showGlow: false,
                                            ),
                                          )
                                        else
                                          Container(
                                            width: 96,
                                            height: 96,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: slide.accentColor
                                                  .withValues(alpha: 0.14),
                                              border: Border.all(
                                                color: Colors.white
                                                    .withValues(alpha: 0.9),
                                                width: 2.5,
                                              ),
                                            ),
                                            child: Icon(
                                              slide.icon,
                                              size: 44,
                                              color: slide.accentColor,
                                            ),
                                          ),
                                        const SizedBox(height: 18),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: dark
                                                ? AppColors.darkSurface
                                                : Colors.white
                                                    .withValues(alpha: 0.88),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            slide.badge,
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: slide.accentColor,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 24),

                                // Editorial Title
                                AuroraEditorialTitle(
                                  prefix: slide.prefix,
                                  italicFirst: slide.italicFirst,
                                  italicSecond: slide.italicSecond,
                                ),
                                const SizedBox(height: 10),

                                // Description
                                Text(
                                  slide.description,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13,
                                    height: 1.55,
                                    color: AppTheme.textSecondary(context),
                                  ),
                                ),
                                const SizedBox(height: 16),

                                // Bullet Highlights
                                for (final item in slide.highlights)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 20,
                                          height: 20,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: slide.accentColor
                                                .withValues(alpha: 0.15),
                                          ),
                                          child: Icon(
                                            Icons.check_rounded,
                                            size: 13,
                                            color: slide.accentColor,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            item,
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                              color:
                                                  AppTheme.textPrimary(context),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Page Indicator Dots
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_slides.length, (i) {
                        final active = i == _currentPage;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          height: 7,
                          width: active ? 24 : 7,
                          decoration: BoxDecoration(
                            color: active
                                ? palette.primary
                                : AppTheme.textSecondary(context)
                                    .withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 18),

                    // Primary CTA Pill Button
                    GestureDetector(
                      onTap: _next,
                      child: Container(
                        width: double.infinity,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: palette.brandGradient,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [
                            BoxShadow(
                              color: palette.primary.withValues(alpha: 0.36),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              isLast ? 'Mulai Sekarang' : 'Lanjut',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                          ],
                        ),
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
}
