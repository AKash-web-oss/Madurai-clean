import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';

enum CleanLogoCrop { full, mark }

class CleanPrimaryLogo extends StatelessWidget {
  const CleanPrimaryLogo({
    super.key,
    required this.width,
    this.height,
    this.crop = CleanLogoCrop.full,
    this.borderRadius = 0,
  });

  final double width;
  final double? height;
  final CleanLogoCrop crop;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final resolvedHeight = height ?? width / _aspectRatio;
    return SizedBox(
      width: width,
      height: resolvedHeight,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: ClipRect(
          child: Align(
            alignment: crop == CleanLogoCrop.full
                ? Alignment.centerLeft
                : Alignment.topLeft,
            widthFactor: 0.5,
            heightFactor: crop == CleanLogoCrop.full ? 1 : 0.62,
            child: Image.asset(
              AppConstants.appLogoSheetAsset,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.high,
              isAntiAlias: true,
            ),
          ),
        ),
      ),
    );
  }

  double get _aspectRatio => crop == CleanLogoCrop.full ? 0.75 : 1.21;
}

class TeamBrandSignature extends StatefulWidget {
  const TeamBrandSignature({
    super.key,
    this.opacity = 0.72,
    this.logoSize = 22,
    this.textColor,
    this.animate = true,
    this.alignment = Alignment.center,
  });

  final double opacity;
  final double logoSize;
  final Color? textColor;
  final bool animate;
  final Alignment alignment;

  @override
  State<TeamBrandSignature> createState() => _TeamBrandSignatureState();
}

class _TeamBrandSignatureState extends State<TeamBrandSignature>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 760),
  );
  late final Animation<double> _fade =
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _controller.forward();
    } else {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textColor = widget.textColor ??
        Theme.of(context).colorScheme.onSurface.withOpacity(0.8);
    return Align(
      alignment: widget.alignment,
      child: FadeTransition(
        opacity: _fade,
        child: Opacity(
          opacity: widget.opacity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                AppConstants.teamLogoAsset,
                width: widget.logoSize,
                height: widget.logoSize,
                filterQuality: FilterQuality.high,
                isAntiAlias: true,
              ),
              const SizedBox(height: 6),
              Text(
                AppConstants.teamCredits,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: textColor,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
