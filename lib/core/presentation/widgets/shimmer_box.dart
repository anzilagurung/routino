import 'package:flutter/material.dart';

import '../resources/colors.dart';

/// Rounded placeholder with an animated highlight sweeping left→right.
/// Used to build skeleton screens while the first payload of data loads,
/// instead of briefly flashing the empty-state UI.
///
/// Palette-aware: base = `subtleFill`, highlight = warm cream so the sweep
/// reads on the app's cream backgrounds without looking cold or grey.
class ShimmerBox extends StatefulWidget {
  const ShimmerBox({
    super.key,
    this.width,
    this.height = 14,
    this.radius = 8,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          // Sweep runs from -1 → 2 so the highlight enters left, crosses the
          // box, and fully exits before repeating.
          final t = _controller.value * 3 - 1;
          return ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) {
              return LinearGradient(
                begin: Alignment(t - 0.6, 0),
                end: Alignment(t + 0.6, 0),
                colors: const [
                  subtleFill,
                  Color(0xFFFDFBF7),
                  subtleFill,
                ],
                stops: const [0.0, 0.5, 1.0],
              ).createShader(bounds);
            },
            child: Container(
              decoration: BoxDecoration(
                color: subtleFill,
                borderRadius: BorderRadius.circular(widget.radius),
              ),
            ),
          );
        },
      ),
    );
  }
}
