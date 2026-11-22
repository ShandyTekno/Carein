import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';

class SectionTitle extends StatelessWidget {
  const SectionTitle(
    this.title, {
    super.key,
    this.actionLabel,
    this.onAction,
    this.showAccent = true,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool showAccent;

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    final palette = ThemeController.palette;

    return Row(
      children: [
        if (showAccent) ...[
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              gradient: palette.brandGradient,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.nunito(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: AppTheme.textPrimary(context),
              letterSpacing: -0.2,
            ),
          ),
        ),
        if (actionLabel != null)
          GestureDetector(
            onTap: onAction,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              decoration: BoxDecoration(
                color: palette.primary.withValues(alpha: dark ? 0.20 : 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                actionLabel!,
                style: GoogleFonts.nunito(
                  color: dark ? palette.primaryLight : palette.primary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
