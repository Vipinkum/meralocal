import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const green = Color(0xFF123B32);
  static const greenLight = Color(0xFF1D6150);
  static const greenDark = Color(0xFF0B2822);
  static const orange = Color(0xFFF4A340);
  static const orangeLight = Color(0xFFF8B964);
  static const offWhite = Color(0xFFF8F7F2);
  static const charcoal = Color(0xFF263238);
  static const muted = Color(0xFF5B6B66);
  static const mint = Color(0xFFE4EFEA);
  static const sand = Color(0xFFFBE3BC);
  static const okBg = Color(0xFFDDF1E6);
  static const okText = Color(0xFF14633E);
  static const warnText = Color(0xFF6B4200);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.green,
      primary: AppColors.green,
      secondary: AppColors.orange,
    ),
    scaffoldBackgroundColor: Colors.transparent,
  );

  // Manrope for Latin text; Noto fonts cover Devanagari, Urdu and Gurmukhi.
  final fallback = <String>[
    GoogleFonts.notoSansDevanagari().fontFamily!,
    GoogleFonts.notoNaskhArabic().fontFamily!,
    GoogleFonts.notoSansGurmukhi().fontFamily!,
  ];

  return base.copyWith(
    textTheme: GoogleFonts.manropeTextTheme(base.textTheme)
        .apply(bodyColor: AppColors.charcoal, displayColor: AppColors.charcoal, fontFamilyFallback: fallback),
    appBarTheme: const AppBarTheme(backgroundColor: Colors.transparent, elevation: 0),
  );
}

/// Soft gradient with green and orange glows. Sits behind every screen so glass cards have something to blur.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFEAF1ED), Color(0xFFF6F3EA), Color(0xFFF9EEDC)],
        ),
      ),
      child: Stack(
        children: [
          const Positioned(top: 300, left: -120, child: _Blob(size: 340, color: Color(0x521F7A63))),
          const Positioned(bottom: 120, right: -130, child: _Blob(size: 360, color: Color(0x6BF4A340))),
          const Positioned(bottom: -80, left: -60, child: _Blob(size: 300, color: Color(0x421F7A63))),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withAlpha(0)]),
        ),
      ),
    );
  }
}

/// Frosted glass card (blur + translucent white + soft shadow).
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.borderColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    final card = Container(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: const [BoxShadow(color: Color(0x1A123B32), blurRadius: 24, offset: Offset(0, 10))],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: const Color(0x8CFFFFFF),
              borderRadius: r,
              border: Border.all(color: borderColor ?? const Color(0xBFFFFFFF)),
            ),
            child: child,
          ),
        ),
      ),
    );
    if (onTap == null) return card;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: card);
  }
}

/// Deep-green header with an orange glow and rounded bottom corners.
class GradientHeader extends StatelessWidget {
  const GradientHeader({super.key, required this.child, this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 24)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.greenLight, AppColors.green, AppColors.greenDark],
          stops: [0, 0.55, 1],
        ),
        boxShadow: [BoxShadow(color: Color(0x47123B32), blurRadius: 30, offset: Offset(0, 14))],
      ),
      child: SafeArea(bottom: false, child: Padding(padding: padding, child: child)),
    );
  }
}

class OrangeButton extends StatelessWidget {
  const OrangeButton({super.key, required this.label, required this.onPressed, this.loading = false, this.icon});

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return Opacity(
      opacity: enabled ? 1 : 0.6,
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(colors: [AppColors.orangeLight, AppColors.orange]),
          boxShadow: const [BoxShadow(color: Color(0x61F4A340), blurRadius: 20, offset: Offset(0, 8))],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: enabled ? onPressed : null,
            child: Center(
              child: loading
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.charcoal))
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[Icon(icon, size: 20, color: AppColors.charcoal), const SizedBox(width: 8)],
                        Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.charcoal)),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class GlassButton extends StatelessWidget {
  const GlassButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: GlassCard(
        padding: EdgeInsets.zero,
        radius: 18,
        onTap: onPressed,
        child: Center(child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, this.warn = false});

  final String label;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: warn ? AppColors.sand : AppColors.okBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: warn ? AppColors.warnText : AppColors.okText),
      ),
    );
  }
}

class RoundIcon extends StatelessWidget {
  const RoundIcon({super.key, required this.icon, this.bg = AppColors.mint, this.size = 44});

  final IconData icon;
  final Color bg;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Icon(icon, size: size * 0.5, color: AppColors.green),
    );
  }
}

/// Maps a category slug from the API to an icon.
IconData categoryIcon(String? slug) {
  switch (slug) {
    case 'electrician':
      return Icons.bolt_rounded;
    case 'plumber':
      return Icons.water_drop_outlined;
    case 'mason':
      return Icons.grid_view_rounded;
    case 'painter':
      return Icons.format_paint_outlined;
    case 'carpenter':
      return Icons.handyman_outlined;
    default:
      return Icons.groups_outlined;
  }
}
