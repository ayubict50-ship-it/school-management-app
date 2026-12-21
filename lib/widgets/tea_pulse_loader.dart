import 'dart:math' as math;
import 'package:flutter/material.dart';

class TeaPulseLoader extends StatefulWidget {
  final double size;
  final String? label;

  const TeaPulseLoader({
    super.key,
    this.size = 64,
    this.label,
  });

  @override
  State<TeaPulseLoader> createState() => _TeaPulseLoaderState();
}

class _TeaPulseLoaderState extends State<TeaPulseLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final t = _controller.value;
            final blink = 0.45 + 0.55 * (0.5 + 0.5 * math.sin(t * math.pi * 4));

            return SizedBox(
              width: widget.size,
              height: widget.size,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: widget.size * (0.86 + 0.12 * blink),
                    height: widget.size * (0.86 + 0.12 * blink),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFD99B52)
                          .withValues(alpha: 0.14 * blink),
                    ),
                  ),
                  Transform.rotate(
                    angle: t * math.pi * 2,
                    child: CustomPaint(
                      size: Size.square(widget.size),
                      painter: _TeaRingPainter(blinkOpacity: blink),
                    ),
                  ),
                  Container(
                    width: widget.size * 0.34,
                    height: widget.size * 0.34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF6F3B1A)
                          .withValues(alpha: 0.35 + 0.65 * blink),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFC68642)
                              .withValues(alpha: 0.55 * blink),
                          blurRadius: 10,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.local_cafe,
                      size: widget.size * 0.2,
                      color: const Color(0xFFFFF8EE),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        if (widget.label != null && widget.label!.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          FadeTransition(
            opacity: Tween<double>(begin: 0.55, end: 1.0).animate(
              CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
            ),
            child: Text(
              widget.label!,
              style: const TextStyle(
                color: Color(0xFF5C3317),
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _TeaRingPainter extends CustomPainter {
  final double blinkOpacity;

  _TeaRingPainter({required this.blinkOpacity});

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.11;
    final rect = Offset.zero & size;
    final insetRect = rect.deflate(stroke / 2);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: [
          const Color(0xFF4A2511).withValues(alpha: 0.12),
          const Color(0xFF6F3B1A).withValues(alpha: blinkOpacity),
          const Color(0xFFC68642),
          const Color(0xFFE8BE8A),
          const Color(0xFF4A2511).withValues(alpha: 0.12),
        ],
        stops: const [0.0, 0.3, 0.6, 0.85, 1.0],
      ).createShader(insetRect);

    canvas.drawArc(insetRect, 0, math.pi * 1.72, false, paint);
  }

  @override
  bool shouldRepaint(covariant _TeaRingPainter oldDelegate) {
    return oldDelegate.blinkOpacity != blinkOpacity;
  }
}
