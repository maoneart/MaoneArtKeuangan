import 'package:flutter/material.dart';

/// Shared soft iOS pastel mesh background for all screens.
class IosMeshBackground extends StatelessWidget {
  final Widget child;

  const IosMeshBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFF2F6FF),
            Color(0xFFF7F9FE),
            Color(0xFFEDF3FC),
          ],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Top-right soft ice-cyan wash
          Positioned(
            top: -90,
            right: -70,
            child: IgnorePointer(
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFFBAE6FD).withValues(alpha: 0.42),
                      const Color(0xFFBAE6FD).withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Top-left soft lavender-blue wash
          Positioned(
            top: -60,
            left: -80,
            child: IgnorePointer(
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFFDDD6FE).withValues(alpha: 0.26),
                      const Color(0xFFDDD6FE).withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Bottom-center subtle sky glow behind floating dock
          Positioned(
            bottom: -110,
            left: 20,
            right: 20,
            child: IgnorePointer(
              child: Container(
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFFDBEAFE).withValues(alpha: 0.36),
                      const Color(0xFFDBEAFE).withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
