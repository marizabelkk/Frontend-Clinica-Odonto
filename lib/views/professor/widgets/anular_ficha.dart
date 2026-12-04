part of '../revisar_fichas_view.dart';

/// Status em que a Coordenação pode anular: o rascunho é do aluno, que o
/// exclui; a anulada já não vale.
const _anulaveis = {'AGUARDANDO_APROVACAO', 'CORRECAO_SOLICITADA', 'APROVADA'};

/// O motivo precisa explicar a anulação: fica no prontuário para sempre.
const _motivoMinimo = 10;

class _AnularCard extends StatelessWidget {
  const _AnularCard({required this.ocupado, required this.onAnular});

  final bool ocupado;
  final VoidCallback onAnular;

  @override
  Widget build(BuildContext context) => AppCard(
    title: 'Anular ficha',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        const _TextoApoio(
          'Use quando a ficha não deve valer, por exemplo se foi feita para '
          'o paciente errado. A anulação não pode ser desfeita.',
        ),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: ocupado ? null : onAnular,
          icon: const Icon(Icons.block, size: 20),
          label: const Text('Anular ficha'),
        ),
      ],
    ),
  );
}

class _AnularSheet extends StatelessWidget {
  const _AnularSheet({
    required this.motivo,
    required this.erro,
    required this.onConfirmar,
  });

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
          Text('Anular ficha', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          const _TextoApoio(
            'A ficha deixa de valer e fica só para consulta, com o motivo, '
            'o seu nome e a data. O aluno e o professor veem a anulação.',
          ),
          const SizedBox(height: AppSpacing.md),
          _CampoObservacao(
            controller: motivo,
            erro: erro,
            label: 'Motivo da anulação',
            helper: 'Obrigatório, com pelo menos $_motivoMinimo caracteres.',
          ),
          const _ErroDecisao(),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: ocupado ? null : onConfirmar,
            child: ocupado ? const _Enviando() : const Text('Anular ficha'),
          ),
        ],
      ),
    );
  }
}
