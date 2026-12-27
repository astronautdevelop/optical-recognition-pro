// lib/widgets/shimmer_progress_bar.dart
import 'package:flutter/material.dart';

/// Progress bar con effetto shimmer.
/// [value] null o <= 0 → indeterminata (shimmer sull'intera barra).
/// [value] > 0 → determinata (fill + shimmer sul riempimento).
class ShimmerProgressBar extends StatefulWidget {
  final double? value;
  final Color color;
  final Color highlight;
  final double height;

  const ShimmerProgressBar({
    super.key,
    required this.value,
    required this.color,
    required this.highlight,
    this.height = 4,
  });

  @override
  State<ShimmerProgressBar> createState() => _ShimmerProgressBarState();
}

class _ShimmerProgressBarState extends State<ShimmerProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1400),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final indeterminate = widget.value == null || widget.value! <= 0;
    final fillFactor = indeterminate ? 1.0 : widget.value!.clamp(0.0, 1.0);

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.height / 2),
      child: SizedBox(
        height: widget.height,
        child: Stack(
          children: [
            // Track
            Container(color: widget.color.withOpacity(0.18)),
            // Fill + shimmer
            FractionallySizedBox(
              widthFactor: fillFactor,
              alignment: Alignment.centerLeft,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  if (w <= 0) return const SizedBox.shrink();
                  return Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      Container(color: widget.color),
                      AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) {
                          final shimmerW = (w * 0.5).clamp(20.0, double.infinity);
                          final left =
                              -shimmerW + _controller.value * (w + shimmerW);
                          return Transform.translate(
                            offset: Offset(left, 0),
                            child: SizedBox(
                              width: shimmerW,
                              height: widget.height,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.transparent,
                                      widget.highlight,
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}