import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF2F241D);
  static const Color primaryDark = Color(0xFF1E1712);
  static const Color primaryLight = Color(0xFFF4EDE3);
  static const Color accent = Color(0xFF9B7E5E);

  static const Color ivory = Color(0xFFF8F4EC);
  static const Color cream = Color(0xFFF2EADC);
  static const Color background = Color(0xFFF8F4EC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceAlt = Color(0xFFFCFAF6);
  static const Color surfaceMuted = Color(0xFFEFE7D9);

  static const Color sidebarBg = Color(0xFF241B15);
  static const Color sidebarSurface = Color(0xFF2E231B);
  static const Color sidebarText = Color(0xFFFBF7F0);
  static const Color sidebarMuted = Color(0xFFC6B7A5);

  static const Color textPrimary = Color(0xFF2B211A);
  static const Color textSecondary = Color(0xFF7C6E60);
  static const Color border = Color(0xFFE8DFD2);
  static const Color borderLight = Color(0xFFF0E9DE);

  static const Color success = Color(0xFF5F7654);
  static const Color warning = Color(0xFFB08543);
  static const Color danger = Color(0xFFA4534B);
  static const Color info = Color(0xFF6E7F8C);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF2F241D), Color(0xFF5B4735)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient sidebarGradient = LinearGradient(
    colors: [Color(0xFF241B15), Color(0xFF33271E)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: const Color(0xFF3E2F23).withValues(alpha: 0.045),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ];

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0xFF3E2F23).withValues(alpha: 0.025),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ];
}
