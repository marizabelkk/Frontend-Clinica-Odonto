import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/paciente_formato.dart';
import '../../../../models/ficha_semiologia_model.dart';
import '../../../../models/paciente_model.dart';
import '../../../../ui/components/components.dart';

/// Paciente e status da ficha, no formulário e no resumo antes de enviar.
class CartaoPacienteFicha extends StatelessWidget {
  const CartaoPacienteFicha({
    required this.paciente,
    required this.atendimentoId,
    required this.ficha,
    super.key,
  });

  final PacienteModel paciente;
  final int atendimentoId;
  final FichaSemiologiaModel ficha;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final nome = paciente.nomeCompleto ?? 'Paciente';
    final dados = [
      if (paciente.cpf != null) 'CPF ${mascararCpf(paciente.cpf)}',
      if (paciente.dataNascimento != null)
        formatarNascimentoComIdade(paciente.dataNascimento),
      if (paciente.sexo != null) paciente.sexo!,
    ].join(' · ');
    final status = AppStatusChip(switch (ficha.status) {
      StatusFicha.rascunho => FichaStatus.rascunho,
      StatusFicha.aguardandoAprovacao => FichaStatus.aguardando,
      StatusFicha.correcaoSolicitada => FichaStatus.correcao,
      StatusFicha.aprovada => FichaStatus.aprovada,
    });
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppAvatar(nome, size: AppAvatarSize.large),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.sm,
              children: [
                Text(nome, style: text.titleLarge),
                if (dados.isNotEmpty)
                  Text(
                    dados,
                    style: text.bodyMedium!.copyWith(
                      color: context.brand.textSecondary,
                    ),
                  ),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    AppIdChip('Atendimento $atendimentoId'),
                    AppIdChip('Ficha ${ficha.id}'),
                    if (context.isCompact) status,
                  ],
                ),
              ],
            ),
          ),
          if (!context.isCompact) ...[
            const SizedBox(width: AppSpacing.lg),
            status,
          ],
        ],
      ),
    );
  }
}
