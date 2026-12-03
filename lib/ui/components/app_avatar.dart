import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

enum AppAvatarSize {
  small(32),
  medium(44),
  large(64);

  const AppAvatarSize(this.value);
  final double value;
}

class AppAvatar extends StatelessWidget {
  const AppAvatar(this.name, {this.size = AppAvatarSize.medium, super.key});

  final String name;
  final AppAvatarSize size;

  static String initialsOf(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.first.isEmpty) return '?';
    final first = parts.first.characters.first;
    final last = parts.length > 1 ? parts.last.characters.first : '';
    return '$first$last'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size.value,
      height: size.value,
      padding: const EdgeInsets.all(AppSpacing.xs),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.brand.navyLight,
        shape: BoxShape.circle,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          initialsOf(name),
          style: Theme.of(context).textTheme.titleMedium!.copyWith(
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    ),
  );
}
