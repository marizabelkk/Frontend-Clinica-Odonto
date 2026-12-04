import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'app_responsive.dart';

/// Margem da página e conteúdo centralizado, com a largura máxima do app.
///
/// Não rola sozinho: coloque dentro da rolagem da página.
class AppPageBody extends StatelessWidget {
  const AppPageBody({required this.child, this.padding, super.key});

  final Widget child;

  /// Padrão: 32 no desktop e 16 nas demais telas.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding:
        padding ??
        EdgeInsets.all(
          context.isExpanded ? AppSpacing.pageExpanded : AppSpacing.pageCompact,
        ),
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
        child: child,
      ),
    ),
  );
}
