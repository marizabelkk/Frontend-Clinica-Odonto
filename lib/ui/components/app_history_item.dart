import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'app_chips.dart';

/// Item de histórico: o que aconteceu, quem fez e quando, e o comentário.
class AppHistoryItem extends StatelessWidget {
  const AppHistoryItem({
    required this.title,
    this.tag,
    this.meta,
    this.comment,
    this.badge,
    super.key,
  });

  final String title;

  /// Destaque abaixo do título. Ex.: "Situação atual".
  final String? tag;

  /// Ex.: "Ana Souza · 30/11/2026 · 20:10".
  final String? meta;
  final String? comment;

  /// Etiqueta ao lado de quem fez. Ex.: "Aluno inativo".
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final comentario = comment?.trim() ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: text.titleMedium),
        if (tag != null)
          Text(
            tag!,
            style: text.labelLarge!.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        if (meta?.isNotEmpty == true || badge != null)
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (meta?.isNotEmpty == true)
                Text(
                  meta!,
                  style: text.bodySmall!.copyWith(
                    color: context.brand.textSecondary,
                  ),
                ),
              if (badge != null) AppIdChip(badge!),
            ],
          ),
        if (comentario.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(comentario, style: text.bodyMedium),
        ],
      ],
    );
  }
}
