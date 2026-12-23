import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/analysis_service.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import '../widgets/aurora_widgets.dart';
import 'analysis_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'recommendation_screen.dart';
import 'routine_screen.dart';

/// Frosted Glass Navigation Shell bergaya Aurora Glassmorphism dengan tombol
/// **Scan** besar menonjol di paling tengah footer (seperti DANA / e-wallet):
/// Beranda · Produk · [ SCAN ] · Riwayat · Profil
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // 0: Beranda, 1: Produk, 2: Riwayat, 3: Profil
  int _index = 0;
  DateTime? _lastBackPressAt;

  void _handleBackAttempt() {
    // Jika bukan di tab Beranda, kembali ke tab Beranda dulu
    if (_index != 0) {
      _goTo(0);
      return;
    }

    // Jika sudah di Beranda, butuh tekan kembali 2x dalam 2 detik untuk keluar
    final now = DateTime.now();
    if (_lastBackPressAt == null ||
        now.difference(_lastBackPressAt!) > const Duration(seconds: 2)) {
      _lastBackPressAt = now;
      ThemeController.triggerHaptic();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Tekan kembali sekali lagi untuk keluar dari Carein',
              style: GoogleFonts.plusJakartaSans(fontSize: 12.5),
            ),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      return;
    }

    SystemNavigator.pop();
  }

  void _goTo(int i) {
    ThemeController.triggerHaptic();
    setState(() => _index = i);
  }

  Future<void> _openScanner() async {
    ThemeController.triggerHaptic();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const Scaffold(
          backgroundColor: Color(0xFFEFECE6),
          body: AnalysisScreen(isActive: true),
        ),
      ),
    );
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _openRoutine() async {
    ThemeController.triggerHaptic();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          body: RoutineScreen(showBackButton: true, onScan: _openScanner),
        ),
      ),
    );
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBackAttempt();
        }
      },
      child: Scaffold(
        extendBody: true,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ValueListenableBuilder<int>(
            valueListenable: AnalysisService.versionNotifier,
            builder: (context, _, __) => IndexedStack(
            index: _index,
            children: [
              HomeScreen(
                onAnalyze: _openScanner,
                onOpenProducts: () => _goTo(1),
                onOpenRoutine: _openRoutine,
              ),
              RecommendationScreen(
                embedded: true,
                onScan: _openScanner,
              ),
              HistoryScreen(onScan: _openScanner),
              ProfileScreen(onOpenHistory: () => _goTo(2)),
            ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _buildDanaStyleBottomNav(context),
      ),
    );
  }

  Widget _buildDanaStyleBottomNav(BuildContext context) {
    final dark = AppTheme.isDark(context);
    final palette = ThemeController.palette;
    final isAuroraDefault = palette.id == 'aurora_glass';

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: [
        // Frosted Glass Footer Bar
        ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(
              decoration: BoxDecoration(
                color: dark
                    ? AppColors.darkSurface.withValues(alpha: 0.90)
                    : Colors.white.withValues(alpha: 0.92),
                border: Border(
                  top: BorderSide(
                    color: dark
                        ? AppColors.darkBorder
                        : const Color(0xFF111318).withValues(alpha: 0.06),
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF20263E)
                        .withValues(alpha: dark ? 0.28 : 0.06),
                    blurRadius: 24,
                    offset: const Offset(0, -6),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Center(
                  heightFactor: 1.0,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: _GlassNavItem(
                              icon: Icons.home_outlined,
                              activeIcon: Icons.home_rounded,
                              label: 'Beranda',
                              isActive: _index == 0,
                              onTap: () => _goTo(0),
                            ),
                          ),
                          Expanded(
                            child: _GlassNavItem(
                              icon: Icons.explore_outlined,
                              activeIcon: Icons.explore_rounded,
                              label: 'Produk',
                              isActive: _index == 1,
                              onTap: () => _goTo(1),
                            ),
                          ),
                          // Ruang tengah untuk tombol Scan besar + label di bawahnya
                          Expanded(
                            child: GestureDetector(
                              onTap: _openScanner,
                              behavior: HitTestBehavior.opaque,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(height: 26),
                                  Text(
                                    'Scan',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: palette.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            child: _GlassNavItem(
                              icon: Icons.bar_chart_outlined,
                              activeIcon: Icons.bar_chart_rounded,
                              label: 'Riwayat',
                              isActive: _index == 2,
                              onTap: () => _goTo(2),
                            ),
                          ),
                          Expanded(
                            child: _ProfileAvatarNavItem(
                              isActive: _index == 3,
                              onTap: () => _goTo(3),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // Tombol SCAN Besar Menonjol di Paling Tengah (ala DANA / E-Wallet)
        Positioned(
          top: -22,
          child: GestureDetector(
            onTap: _openScanner,
            child: Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: isAuroraDefault
                    ? const RadialGradient(
                        center: Alignment(-0.35, -0.35),
                        radius: 1.0,
                        colors: [
                          Color(0xFFE6ADFF),
                          Color(0xFFA879D9),
                          Color(0xFF6F8BF7),
                        ],
                        stops: [0.0, 0.52, 1.0],
                      )
                    : palette.brandGradient,
                border: Border.all(
                  color: dark ? AppColors.darkSurface : Colors.white,
                  width: 4.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: palette.primary.withValues(alpha: 0.44),
                    blurRadius: 22,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Center(
                child: FaceScanIcon(size: 28, color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GlassNavItem extends StatelessWidget {
  const _GlassNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeColor = AppTheme.textPrimary(context);
    final inactiveColor = AppTheme.textSecondary(context).withValues(alpha: 0.72);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isActive ? activeIcon : icon,
            size: 22,
            color: isActive ? activeColor : inactiveColor,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
              color: isActive ? activeColor : inactiveColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileAvatarNavItem extends StatelessWidget {
  const _ProfileAvatarNavItem({
    required this.isActive,
    required this.onTap,
  });

  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeColor = AppTheme.textPrimary(context);
    final inactiveColor = AppTheme.textSecondary(context).withValues(alpha: 0.72);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: ValueListenableBuilder<String>(
        valueListenable: AuthService.userNameNotifier,
        builder: (context, name, _) {
          final initial = name.isNotEmpty ? name[0].toUpperCase() : 'C';
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFFA1C5FF), Color(0xFFE3C9F8)],
                  ),
                  border: Border.all(
                    color: isActive
                        ? activeColor
                        : activeColor.withValues(alpha: 0.18),
                    width: isActive ? 1.8 : 1.2,
                  ),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: AppColors.auroraViolet.withValues(alpha: 0.35),
                            blurRadius: 8,
                          ),
                        ]
                      : [],
                ),
                child: Text(
                  initial,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Profil',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                  color: isActive ? activeColor : inactiveColor,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
