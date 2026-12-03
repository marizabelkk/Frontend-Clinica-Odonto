import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Emblema oficial em círculo branco com borda dourada.
class AppLogo extends StatelessWidget {
  const AppLogo({this.size = 36, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: EdgeInsets.all(size / 12),
    decoration: BoxDecoration(
      color: Colors.white,
      shape: BoxShape.circle,
      border: Border.all(color: context.brand.gold, width: 2),
    ),
    child: ClipOval(
      child: Image.asset(
        'assets/images/uninassau_odontologia_logo.png',
        fit: BoxFit.contain,
        semanticLabel: 'Odontologia UNINASSAU',
      ),
    ),
  );
}

/// Branco a 72%, para textos secundários sobre o azul da marca.
Color get onNavySecondary => Colors.white.withValues(alpha: .72);
