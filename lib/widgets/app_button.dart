import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.outlined = false,
    this.isLoading = false,
    this.useGradient = true,
    this.height = 54,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool outlined;
  final bool isLoading;
  final bool useGradient;
  final double height;

  @override
  Widget build(BuildContext context) {
    final palette = ThemeController.palette;
    final dark = AppTheme.isDark(context);

    if (outlined) {
      return SizedBox(
        width: double.infinity,
        height: height,
        child: OutlinedButton(
          onPressed: isLoading
              ? null
              : () {
                  ThemeController.triggerHaptic();
                  onPressed?.call();
                },
          style: OutlinedButton.styleFrom(
            backgroundColor: dark ? AppColors.darkSurface : Colors.white,
            foregroundColor: palette.primary,
            side: BorderSide(
              color: dark ? AppColors.darkBorder : AppColors.border,
              width: 1.4,
            ),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0,
          ),
          child: _buildContent(context, dark ? palette.primaryLight : palette.primary),
        ),
      );
    }

    if (useGradient && onPressed != null && !isLoading) {
      return AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: double.infinity,
        height: height,
        decoration: BoxDecoration(
          gradient: palette.brandGradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppTheme.brandGlow,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              ThemeController.triggerHaptic();
              onPressed?.call();
            },
            borderRadius: BorderRadius.circular(16),
            child: Center(
              child: _buildContent(context, Colors.white),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      height: height,
      child: FilledButton(
        onPressed: isLoading
            ? null
            : () {
                ThemeController.triggerHaptic();
                onPressed?.call();
              },
        style: FilledButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: _buildContent(context, Colors.white),
      ),
    );
  }

  Widget _buildContent(BuildContext context, Color color) {
    if (isLoading) {
      return SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.4,
          valueColor: AlwaysStoppedAnimation<Color>(color),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
