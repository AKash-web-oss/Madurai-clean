import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class PremiumCard extends StatelessWidget {
  const PremiumCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.color,
    this.borderColor,
    this.elevated = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(28);
    final effectiveColor = color ??
        (theme.brightness == Brightness.dark
            ? const Color(0xCC10251D)
            : Colors.white.withOpacity(0.72));
    final card = ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          padding: padding,
          decoration: BoxDecoration(
            color: effectiveColor,
            gradient: color == null && theme.brightness == Brightness.light
                ? AppColors.glassGradient
                : null,
            borderRadius: radius,
            boxShadow: !elevated
                ? null
                : [
                    BoxShadow(
                      color: AppColors.nightNavy.withOpacity(
                        theme.brightness == Brightness.dark ? 0.36 : 0.12,
                      ),
                      blurRadius: 30,
                      offset: const Offset(0, 18),
                    ),
                  ],
            border: Border.all(
              color: borderColor ??
                  (theme.brightness == Brightness.dark
                      ? Colors.white24
                      : Colors.white.withOpacity(0.78)),
              width: 1.5,
            ),
          ),
          child: child,
        ),
      ),
    );

    if (onTap == null) {
      return card;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: card,
      ),
    );
  }
}
