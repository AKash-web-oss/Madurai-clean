import 'package:flutter/material.dart';

import '../constants/app_constants.dart';

enum OpsLogoCrop { full, mark }

class OpsPrimaryLogo extends StatelessWidget {
  const OpsPrimaryLogo({
    super.key,
    required this.width,
    this.height,
    this.crop = OpsLogoCrop.full,
    this.borderRadius = 0,
  });

  final double width;
  final double? height;
  final OpsLogoCrop crop;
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
            alignment: crop == OpsLogoCrop.full
                ? Alignment.centerRight
                : Alignment.topRight,
            widthFactor: 0.5,
            heightFactor: crop == OpsLogoCrop.full ? 1 : 0.62,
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

  double get _aspectRatio => crop == OpsLogoCrop.full ? 0.75 : 1.21;
}

class OpsHoverScale extends StatefulWidget {
  const OpsHoverScale({
    super.key,
    required this.child,
    this.scale = 1.03,
    this.duration = const Duration(milliseconds: 180),
  });

  final Widget child;
  final double scale;
  final Duration duration;

  @override
  State<OpsHoverScale> createState() => _OpsHoverScaleState();
}

class _OpsHoverScaleState extends State<OpsHoverScale> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: AnimatedScale(
        duration: widget.duration,
        curve: Curves.easeOutCubic,
        scale: _hovering ? widget.scale : 1,
        child: widget.child,
      ),
    );
  }
}

class TeamBrandSignature extends StatefulWidget {
  const TeamBrandSignature({
    super.key,
    this.opacity = 0.7,
    this.logoSize = 20,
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
        Theme.of(context).colorScheme.onSurface.withOpacity(0.78);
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
