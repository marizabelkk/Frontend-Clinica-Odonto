import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class LinhaDourada extends StatelessWidget {
  const LinhaDourada({this.width = 32, super.key});

  final double width;

  @override
  Widget build(BuildContext context) =>
      Container(width: width, height: 3, color: context.brand.gold);
}
