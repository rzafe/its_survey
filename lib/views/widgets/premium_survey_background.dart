import 'package:flutter/material.dart';

import '../../utilities/_utils.dart';

class PremiumSurveyBackground extends StatelessWidget {
  const PremiumSurveyBackground({
    super.key,
    required this.child,
    this.useSafeArea = false,
  });

  final Widget child;
  final bool useSafeArea;

  @override
  Widget build(BuildContext context) {
    final content = useSafeArea ? SafeArea(child: child) : child;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF0F234A),
            Color(0xFF1C3E83),
            Color(0xFFF2F6FF),
          ],
          stops: [0.0, 0.38, 1.0],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -120,
            right: -80,
            child: _glowBall(
              size: width(context) * 0.6,
              color: premiumSky.withOpacity(0.22),
            ),
          ),
          Positioned(
            top: 150,
            left: -90,
            child: _glowBall(
              size: width(context) * 0.45,
              color: Colors.white.withOpacity(0.16),
            ),
          ),
          Positioned(
            bottom: -80,
            right: -50,
            child: _glowBall(
              size: width(context) * 0.55,
              color: premiumMint.withOpacity(0.18),
            ),
          ),
          content,
        ],
      ),
    );
  }

  Widget _glowBall({required double size, required Color color}) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
        ),
      ),
    );
  }
}
