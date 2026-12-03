import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

extension AppResponsiveX on BuildContext {
  double get _width => MediaQuery.sizeOf(this).width;
  bool get isCompact => _width < AppBreakpoints.medium;
  bool get isExpanded => _width >= AppBreakpoints.expanded;

  /// Altura de botões e buscas: 48 no mobile, 40 no desktop.
  double get controlHeight => isExpanded ? 40 : 48;
}
