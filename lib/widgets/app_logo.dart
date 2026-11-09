import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart'; // 1. Importez le package

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 96});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(size * 0.26),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.26),
        child: Padding(
          padding: const EdgeInsets.all(12.0), // Ajustez le padding si besoin
          child: SvgPicture.asset(
            'assets/images/logo.svg', // 2. Utilisez SvgPicture.asset
          ),
        ),
      ),
    );
  }
}