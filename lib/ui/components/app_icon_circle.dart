import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class AppIconCircle extends StatelessWidget {
  const AppIconCircle(
    this.icon, {
    this.size = 44,
    this.backgroundColor,
    this.foregroundColor,
    super.key,
  });

  final IconData icon;
  final double size;

  /// Cores só mudam em KPI de status (seção 6.14).
  final Color? backgroundColor, foregroundColor;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: backgroundColor ?? context.brand.navyLight,
      shape: BoxShape.circle,
    ),
    child: Icon(
      icon,
      size: size / 2,
      color: foregroundColor ?? Theme.of(context).colorScheme.primary,
    ),
  );
}
