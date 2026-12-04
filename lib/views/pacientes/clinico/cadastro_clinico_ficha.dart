import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../ui/components/components.dart';
import '../../../view_models/paciente_view_model.dart';
import 'blocos_clinicos.dart';

/// Listas clínicas do paciente dentro da ficha que o aluno preenche.
class CadastroClinicoFicha extends StatelessWidget {
  const CadastroClinicoFicha({
    required this.pacienteId,
    required this.aoMudar,
    super.key,
  });

  final int pacienteId;
  final VoidCallback aoMudar;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    // Modelo próprio: não mexe no prontuário aberto por baixo.
    create: (context) => PacienteViewModel(
      repository: context.read<PacienteViewModel>().repository,
    )..loadProntuario(pacienteId),
    child: Consumer<PacienteViewModel>(
      builder: (context, model, _) {
        final prontuario = model.prontuario;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            const AppNotice(
              title: 'Cadastre também no resumo do paciente',
              message:
                  'O texto acima fica só na ficha. O que você adicionar aqui '
                  'é salvo na hora no prontuário, mesmo sem enviar a ficha.',
            ),
            if (prontuario != null)
              BlocosClinicos(
                prontuario: prontuario,
                podeEditar: true,
                aoMudar: () async {
                  aoMudar();
                  final atualizou = await model.atualizarProntuario(pacienteId);
                  if (!atualizou && context.mounted) {
                    showAppSnackBar(
                      context,
                      'Foi salvo, mas a lista não atualizou.',
                    );
                  }
                },
              )
            else if (model.errorMessage != null)
              AppErrorState(
                title: 'Não foi possível carregar o resumo do paciente',
                message: model.errorMessage,
                onRetry: () => model.loadProntuario(pacienteId),
              )
            else
              const Text('Carregando…'),
          ],
        );
      },
    ),
  );
}
