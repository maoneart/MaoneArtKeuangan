import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Glossy 3D stacked digital wallet illustration (generic symbols only).
class WalletHeroIllustration extends StatelessWidget {
  final double size;

  const WalletHeroIllustration({super.key, this.size = 110});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 0.9,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Soft cyan/blue ambient glow behind wallet
          Positioned(
            right: -6,
            bottom: -6,
            child: Container(
              width: size * 0.88,
              height: size * 0.88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF00C6FF).withValues(alpha: 0.45),
                    const Color(0xFF0066FF).withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          // Back card (warm cream/gold glass)
          Positioned(
            top: 4,
            right: 8,
            child: Transform.rotate(
              angle: 0.14,
              child: Container(
                width: size * 0.68,
                height: size * 0.48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFFFE4C4),
                      Color(0xFFF3C69F),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.65),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Middle card (soft sky/cyan acrylic)
          Positioned(
            top: 12,
            right: 12,
            child: Transform.rotate(
              angle: -0.04,
              child: Container(
                width: size * 0.72,
                height: size * 0.50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF93C5FD),
                      Color(0xFF60A5FA),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.7),
                    width: 1.2,
                  ),
                ),
              ),
            ),
          ),
          // Front main wallet body (glossy 3D blue glass)
          Positioned(
            bottom: 4,
            right: 4,
            child: Transform.rotate(
              angle: -0.06,
              child: Container(
                width: size * 0.76,
                height: size * 0.56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF60A5FA),
                      Color(0xFF1D4ED8),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.65),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.25),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    // Specular top highlight
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: size * 0.24,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.white.withValues(alpha: 0.35),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Generic wallet/card emblem
                    Center(
                      child: Container(
                        width: size * 0.28,
                        height: size * 0.28,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.45),
                            width: 1,
                          ),
                        ),
                        child: Icon(
                          Icons.account_balance_wallet_rounded,
                          color: Colors.white.withValues(alpha: 0.95),
                          size: size * 0.16,
                        ),
                      ),
                    ),
                    // Subtle chip accent
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Transform.rotate(
                        angle: math.pi / 12,
                        child: Container(
                          width: 10,
                          height: 7,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
