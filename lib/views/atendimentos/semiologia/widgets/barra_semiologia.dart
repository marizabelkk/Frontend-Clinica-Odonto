import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../ui/components/components.dart';

class BarraSemiologia extends StatelessWidget {
  const BarraSemiologia({
    required this.erro,
    required this.mostrarSalvo,
    required this.ocupado,
    required this.corrigindo,
    required this.onSalvar,
    required this.onRevisar,
    super.key,
  });

  final String? erro;
  final bool mostrarSalvo, ocupado, corrigindo;
  final VoidCallback onSalvar, onRevisar;

  @override
  Widget build(BuildContext context) {
    const padding = EdgeInsets.symmetric(horizontal: AppSpacing.sm);
    return AppActionBar(
      notice: erro != null
          ? AppNotice.error(
              title: 'Não foi possível salvar a ficha',
              message: erro,
            )
          : mostrarSalvo
          ? const AppNotice(title: 'Rascunho salvo.')
          : null,
      children: [
        OutlinedButton(
          style: OutlinedButton.styleFrom(padding: padding),
          onPressed: ocupado ? null : onSalvar,
          child: const Text('Salvar rascunho', textAlign: TextAlign.center),
        ),
        FilledButton(
          style: FilledButton.styleFrom(padding: padding),
          onPressed: ocupado ? null : onRevisar,
          child: Text(
            ocupado
                ? 'Salvando…'
                : corrigindo
                ? 'Revisar e reenviar'
                : 'Revisar e enviar',
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
