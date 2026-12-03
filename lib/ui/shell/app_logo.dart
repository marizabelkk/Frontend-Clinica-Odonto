import 'package:flutter/material.dart';

/// Emblema oficial: a própria imagem já é um círculo com borda.
class AppLogo extends StatelessWidget {
  const AppLogo({this.size = 36, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => ClipOval(
    child: Image.asset(
      'assets/images/uninassau_odontologia_logo.png',
      width: size,
      height: size,
      // Nítida mesmo muito reduzida.
      filterQuality: FilterQuality.medium,
      semanticLabel: 'Odontologia UNINASSAU',
    ),
  );
}

/// Branco a 72%, para textos secundários sobre o azul da marca.
Color get onNavySecondary => Colors.white.withValues(alpha: .72);
