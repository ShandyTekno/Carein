import 'package:flutter/material.dart';

class AiskinLogo extends StatelessWidget {
  const AiskinLogo({
    super.key,
    this.size = 88,
    this.showGlow = true,
  });

  final double size;
  final bool showGlow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: showGlow
            ? [
                BoxShadow(
                  color: const Color(0xFFF472B6).withValues(alpha: 0.35),
                  blurRadius: size * 0.32,
                  offset: Offset(0, size * 0.10),
                ),
                BoxShadow(
                  color: const Color(0xFFFFA5A5).withValues(alpha: 0.25),
                  blurRadius: size * 0.18,
                  offset: Offset(0, size * 0.04),
                ),
              ]
            : null,
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/carein_logo.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            // Fallback elegan jika gambar belum ter-render
            return Container(
              width: size,
              height: size,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFFFAAA6), Color(0xFFF472B6)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.face_retouching_natural_rounded,
                color: Colors.white,
                size: size * 0.52,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Alias nama baru CareinLogo
typedef CareinLogo = AiskinLogo;
