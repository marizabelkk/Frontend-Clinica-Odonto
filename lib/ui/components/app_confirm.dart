import 'package:flutter/material.dart';

import 'app_danger_button.dart';

/// Pergunta antes de uma ação. Devolve `true` só se a pessoa confirmar.
Future<bool> showAppConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancelar',

  /// Botão vermelho: para excluir, desativar ou sair da conta.
  bool destructive = true,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) {
        void confirm() => Navigator.pop(context, true);
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(cancelLabel),
            ),
            destructive
                ? AppDangerButton.filled(
                    label: confirmLabel,
                    onPressed: confirm,
                  )
                : FilledButton(onPressed: confirm, child: Text(confirmLabel)),
          ],
        );
      },
    ) ??
    false;
