import 'dart:ui';

import 'package:flutter/material.dart';

class LoginBackdrop extends StatelessWidget {
  const LoginBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE7EEF6), Color(0xFFF5F8FC), Color(0xFFE5EDF6)],
        ),
      ),
      child: Stack(
        children: const [
          Positioned(
            top: -110,
            left: -90,
            child: _BlurredOrb(size: 360, color: Color(0xAA80A8D0)),
          ),
          Positioned(
            right: -100,
            bottom: -130,
            child: _BlurredOrb(size: 400, color: Color(0x998EBED5)),
          ),
          Positioned(
            top: 130,
            right: 90,
            child: _BlurredOrb(size: 160, color: Color(0x668CA2D0)),
          ),
        ],
      ),
    );
  }
}

class _BlurredOrb extends StatelessWidget {
  const _BlurredOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 46, sigmaY: 46),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
        ),
      ),
    );
  }
}
