import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class OpsCard extends StatelessWidget {
  const OpsCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(28);
    final card = ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          padding: padding,
          decoration: BoxDecoration(
            color: color ??
                (theme.brightness == Brightness.dark
                    ? const Color(0xCC101827)
                    : Colors.white.withOpacity(0.74)),
            gradient: color == null && theme.brightness == Brightness.light
                ? AppColors.glassGradient
                : null,
            borderRadius: radius,
            border: Border.all(
              color: theme.brightness == Brightness.dark
                  ? Colors.white24
                  : Colors.white.withOpacity(0.82),
              width: 1.6,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.navy.withOpacity(
                  theme.brightness == Brightness.dark ? 0.34 : 0.12,
                ),
                blurRadius: 30,
                offset: const Offset(0, 18),
              ),
            ],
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
