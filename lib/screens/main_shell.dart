import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import 'analysis_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

/// Holds the responsive bottom navigation and the four main tabs.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with TickerProviderStateMixin {
  int _index = 0;

  void _goTo(int i) {
    ThemeController.triggerHaptic();
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: IndexedStack(
            index: _index,
            children: [
              HomeScreen(onAnalyze: () => _goTo(1)),
              AnalysisScreen(isActive: _index == 1),
              const HistoryScreen(),
              ProfileScreen(onOpenHistory: () => _goTo(2)),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    final dark = AppTheme.isDark(context);
    final palette = ThemeController.palette;

    return Container(
      decoration: BoxDecoration(
        color: dark ? AppColors.darkSurface : AppColors.surface,
        border: Border(
          top: BorderSide(
            color: dark ? AppColors.darkBorder : AppColors.border,
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.25 : 0.06),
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
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _NavItem(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    label: 'Beranda',
                    isActive: _index == 0,
                    palette: palette,
                    dark: dark,
                    onTap: () => _goTo(0),
                  ),
                  _NavItem(
                    icon: Icons.face_retouching_natural_outlined,
                    activeIcon: Icons.face_retouching_natural,
                    label: 'Analisis',
                    isActive: _index == 1,
                    palette: palette,
                    dark: dark,
                    onTap: () => _goTo(1),
                    isHighlighted: true,
                  ),
                  _NavItem(
                    icon: Icons.bar_chart_outlined,
                    activeIcon: Icons.bar_chart_rounded,
                    label: 'Riwayat',
                    isActive: _index == 2,
                    palette: palette,
                    dark: dark,
                    onTap: () => _goTo(2),
                  ),
                  _NavItem(
                    icon: Icons.person_outline_rounded,
                    activeIcon: Icons.person_rounded,
                    label: 'Profil',
                    isActive: _index == 3,
                    palette: palette,
                    dark: dark,
                    onTap: () => _goTo(3),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.palette,
    required this.dark,
    required this.onTap,
    this.isHighlighted = false,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final AppThemePalette palette;
  final bool dark;
  final VoidCallback onTap;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    if (isHighlighted) {
      return GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            gradient: isActive
                ? palette.brandGradient
                : LinearGradient(
                    colors: dark
                        ? [AppColors.darkSurfaceElevated, AppColors.darkBorder]
                        : [palette.softPrimary, palette.lightPrimary],
                  ),
            shape: BoxShape.circle,
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: palette.primary.withValues(alpha: 0.40),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : [],
          ),
          child: Icon(
            isActive ? activeIcon : icon,
            size: 26,
            color: isActive ? Colors.white : palette.primary,
          ),
        ),
      );
    }

    final inactiveColor = dark ? AppColors.darkSubtext : AppColors.lightGrey;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 66,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              width: 46,
              height: 34,
              decoration: BoxDecoration(
                color: isActive
                    ? palette.primary.withValues(alpha: dark ? 0.22 : 0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isActive ? activeIcon : icon,
                size: 22,
                color: isActive
                    ? (dark ? palette.primaryLight : palette.primary)
                    : inactiveColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.nunito(
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                color: isActive
                    ? (dark ? palette.primaryLight : palette.primary)
                    : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
