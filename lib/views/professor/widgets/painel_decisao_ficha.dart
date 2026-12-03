part of '../revisar_fichas_view.dart';

/// Painel de decisão do computador.
class _PainelDecisao extends StatelessWidget {
  const _PainelDecisao({
    required this.observacao,
    required this.erro,
    required this.onDecidir,
  });

  final TextEditingController observacao;
  final ValueNotifier<String?> erro;
  final ValueChanged<DecisaoProfessor> onDecidir;

  @override
  Widget build(BuildContext context) {
    final ocupado = context.watch<ProfessorViewModel>().isSubmittingDecision;
    return AppCard(
      title: 'Decisão',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Dicas(),
          const SizedBox(height: AppSpacing.md),
          _CampoObservacao(
            controller: observacao,
            erro: erro,
            label: 'Comentário para o aluno',
            helper: 'Obrigatório para solicitar correção.',
          ),
          const _ErroDecisao(),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: ocupado
                ? null
                : () => onDecidir(DecisaoProfessor.aprovada),
            child: ocupado ? const _Enviando() : const Text('Aprovar'),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            onPressed: ocupado
                ? null
                : () => onDecidir(DecisaoProfessor.correcaoSolicitada),
            child: const Text('Solicitar correção'),
          ),
          const SizedBox(height: AppSpacing.lg),
          const _AvisoAprovacao(),
        ],
      ),
    );
  }
}

/// Botões fixos no rodapé, nas telas sem espaço para o painel.
class _BarraDecisao extends StatelessWidget {
  const _BarraDecisao({required this.ocupado, required this.onEscolher});

  final bool ocupado;
  final ValueChanged<DecisaoProfessor> onEscolher;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const padding = EdgeInsets.symmetric(horizontal: AppSpacing.sm);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(padding: padding),
              onPressed: ocupado
                  ? null
                  : () => onEscolher(DecisaoProfessor.correcaoSolicitada),
              child: const Text(
                'Solicitar correção',
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(padding: padding),
              onPressed: ocupado
                  ? null
                  : () => onEscolher(DecisaoProfessor.aprovada),
              child: const Text('Aprovar'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Painel de decisão aberto pela barra do rodapé.
class _DecisaoSheet extends StatelessWidget {
  const _DecisaoSheet({
    required this.decisao,
    required this.observacao,
    required this.erro,
    required this.onConfirmar,
  });

  final DecisaoProfessor decisao;
  final TextEditingController observacao;
  final ValueNotifier<String?> erro;
  final VoidCallback onConfirmar;

  @override
  Widget build(BuildContext context) {
    final ocupado = context.watch<ProfessorViewModel>().isSubmittingDecision;
    final aprovar = decisao == DecisaoProfessor.aprovada;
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
            aprovar ? 'Aprovar ficha' : 'Solicitar correção',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const _Dicas(),
          const SizedBox(height: AppSpacing.md),
          _CampoObservacao(
            controller: observacao,
            erro: erro,
            label: 'Comentário para o aluno',
            helper: aprovar ? 'Opcional.' : 'Obrigatório.',
          ),
          if (aprovar) ...[
            const SizedBox(height: AppSpacing.md),
            const _AvisoAprovacao(),
          ],
          const _ErroDecisao(),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: ocupado ? null : onConfirmar,
            child: ocupado
                ? const _Enviando()
                : Text(aprovar ? 'Aprovar' : 'Enviar para correção'),
          ),
        ],
      ),
    );
  }
}

class _CampoObservacao extends StatelessWidget {
  const _CampoObservacao({
    required this.controller,
    required this.erro,
    required this.label,
    required this.helper,
  });

  final TextEditingController controller;
  final ValueNotifier<String?> erro;
  final String label, helper;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: erro,
    builder: (context, mensagem, _) => AppTextField(
      label: label,
      hint: 'Escreva suas orientações...',
      helper: helper,
      controller: controller,
      minLines: 3,
      maxLines: 5,
      maxLength: 1000,
      keyboardType: TextInputType.multiline,
      textCapitalization: TextCapitalization.sentences,
      forceErrorText: mensagem,
      onChanged: (_) => erro.value = null,
    ),
  );
}

class _ErroDecisao extends StatelessWidget {
  const _ErroDecisao();

  @override
  Widget build(BuildContext context) {
    final mensagem = context.watch<ProfessorViewModel>().errorMessage;
    if (mensagem == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Semantics(
        liveRegion: true,
        child: AppNotice.error(title: mensagem),
      ),
    );
  }
}

class _Enviando extends StatelessWidget {
  const _Enviando();

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: 20,
    child: CircularProgressIndicator(
      strokeWidth: 2,
      semanticsLabel: 'Enviando',
    ),
  );
}

class _AvisoAprovacao extends StatelessWidget {
  const _AvisoAprovacao();

  @override
  Widget build(BuildContext context) => Text(
    'Ao aprovar, a ficha será finalizada e ficará disponível no prontuário do paciente.',
    style: Theme.of(
      context,
    ).textTheme.bodySmall!.copyWith(color: context.brand.textSecondary),
  );
}

class _Dicas extends StatelessWidget {
  const _Dicas();

  static const _dicas = [
    'Verifique se todas as seções foram preenchidas corretamente',
    'Confira a coerência das informações',
    'Avalie o diagnóstico e plano propostos',
    'Deixe observações claras ao solicitar correções',
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ExpansionTile(
      title: Text('Dicas para revisão', style: text.labelLarge),
      leading: const Icon(Icons.info_outline, size: 20),
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: AppSpacing.sm),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      shape: const Border(),
      children: [
        for (final dica in _dicas)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Text(
              '• $dica',
              style: text.bodyMedium!.copyWith(
                color: context.brand.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}
