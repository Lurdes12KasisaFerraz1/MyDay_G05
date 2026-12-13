import 'package:flutter/material.dart';

import '../utils/app_colors.dart';

/// Fundo escuro com gradiente e dois brilhos suaves, comum a todos os ecrãs.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child, this.splash = false});

  final Widget child;

  /// Ecrã de abertura (01 do mockup): brilho dourado em cima à esquerda e
  /// dois azuis, um à direita e outro em baixo à esquerda.
  final bool splash;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
      child: Stack(
        children: [
          if (splash) ...const [
            Positioned(
                top: -40,
                left: -130,
                child: _Glow(color: Color(0x40F2B33D), size: 400)),
            Positioned(
                top: 190,
                right: -150,
                child: _Glow(color: Color(0x523A93FF), size: 440)),
            Positioned(
                top: 380,
                left: -120,
                child: _Glow(color: Color(0x2E3A93FF), size: 380)),
          ] else ...const [
            Positioned(
                top: 40,
                right: -160,
                child: _Glow(color: Color(0x243A93FF), size: 420)),
            Positioned(
                top: -120,
                left: -150,
                child: _Glow(color: Color(0x12F2B33D), size: 400)),
          ],
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, Colors.transparent]),
        ),
      ),
    );
  }
}
