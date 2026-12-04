part of '../revisar_fichas_view.dart';

/// Nas fichas aprovadas, para corrigir uma aprovação errada.
class _ReabrirCard extends StatelessWidget {
  const _ReabrirCard({required this.ocupado, required this.onReabrir});

  final bool ocupado;
  final VoidCallback onReabrir;

  @override
  Widget build(BuildContext context) => AppCard(
    title: 'Aprovada com erro?',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        const _TextoApoio(
          'Reabra a ficha para o aluno corrigir e enviar de novo.',
        ),
        OutlinedButton(
          onPressed: ocupado ? null : onReabrir,
          child: const Text('Reabrir para correção'),
        ),
      ],
    ),
  );
}

class _ReabrirSheet extends StatelessWidget {
  const _ReabrirSheet({
    required this.motivo,
    required this.erro,
    required this.onConfirmar,
    this.aviso,
  });

  /// Aviso de aluno inativo, quando for o caso.
  final Widget? aviso;
  final TextEditingController motivo;
  final ValueNotifier<String?> erro;
  final VoidCallback onConfirmar;

  @override
  Widget build(BuildContext context) {
    final ocupado = context.watch<ProfessorViewModel>().isSubmittingDecision;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Reabrir para correção',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          const _TextoApoio(
            'O aluno vai ver o motivo. O texto aprovado será substituído '
            'quando o aluno corrigir a ficha.',
          ),
          if (aviso case final aviso?) ...[
            const SizedBox(height: AppSpacing.md),
            aviso,
          ],
          const SizedBox(height: AppSpacing.md),
          _CampoObservacao(
            controller: motivo,
            erro: erro,
            label: 'Motivo da reabertura',
            helper: 'Obrigatório.',
          ),
          const _ErroDecisao(),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: ocupado ? null : onConfirmar,
            child: ocupado ? const _Enviando() : const Text('Reabrir ficha'),
          ),
        ],
      ),
    );
  }
}
