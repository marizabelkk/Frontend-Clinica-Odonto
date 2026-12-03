import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'app_responsive.dart';

class AppSearchField extends StatelessWidget {
  const AppSearchField({
    this.controller,
    this.focusNode,
    this.suffix,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.readOnly = false,
    this.floating = false,
    this.hint = 'Buscar paciente por nome, CPF ou código do prontuário',
    super.key,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final Widget? suffix;
  final ValueChanged<String>? onChanged, onSubmitted;
  final VoidCallback? onTap;
  final bool readOnly;

  /// Sombra leve, só quando sobreposto ao HeroHeader.
  final bool floating;
  final String hint;

  @override
  Widget build(BuildContext context) => Material(
    elevation: floating ? 2 : 0,
    color: Theme.of(context).colorScheme.surface,
    borderRadius: BorderRadius.circular(AppRadius.md),
    child: TextField(
      controller: controller,
      focusNode: focusNode,
      readOnly: readOnly,
      onTap: onTap,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      textInputAction: TextInputAction.search,
      style: Theme.of(context).textTheme.bodyMedium,
      decoration: InputDecoration(
        hintText: hint,
        hintMaxLines: 1,
        isDense: true,
        constraints: BoxConstraints(minHeight: context.controlHeight),
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: (context.controlHeight - 20) / 2,
        ),
        suffixIcon: suffix,
        prefixIcon: const Icon(Icons.search, size: 20),
        prefixIconConstraints: BoxConstraints(
          minWidth: 44,
          minHeight: context.controlHeight,
        ),
      ),
    ),
  );
}
