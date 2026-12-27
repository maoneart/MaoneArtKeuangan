import 'package:flutter/material.dart';

/// Shared background using Bg aplikasi.png across all screens.
class IosMeshBackground extends StatelessWidget {
  final Widget child;

  const IosMeshBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFEEF4FC),
            Color(0xFFF6F8FD),
            Color(0xFFEBF1FA),
          ],
        ),
      ),
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              top: 0,
              left: 0,
              width: screenSize.width,
              height: screenSize.height,
              child: IgnorePointer(
                child: Image.asset(
                  'assets/images/bg_aplikasi.png',
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}
