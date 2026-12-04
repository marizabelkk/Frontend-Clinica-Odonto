part of '../revisar_fichas_view.dart';

class _OdontogramaAba extends StatelessWidget {
  const _OdontogramaAba({required this.info, required this.details});

  final _Info info;
  final FichaDetalhesModel? details;

  /// Última vez que a ficha voltou para o aluno, por correção ou reabertura.
  DateTime? get _ultimaCorrecao {
    DateTime? ultima;
    for (final d in details?.decisoes ?? const <DecisaoRegistradaModel>[]) {
      final data = d.criadoEm;
      if (d.decisao != 'CORRECAO_SOLICITADA' || data == null) continue;
      if (ultima == null || data.isAfter(ultima)) ultima = data;
    }
    return ultima;
  }

  @override
  Widget build(BuildContext context) {
    final prontuarioId = info.paciente['prontuario_id'];
    final atendimentoId = info.data['atendimento_id'];
    if (prontuarioId is! int || atendimentoId is! int) {
      return const AppCard(
        title: 'Odontograma',
        child: _TextoApoio('Esta ficha não informa o prontuário do paciente.'),
      );
    }
    return OdontogramaDaFicha(
      prontuarioId: prontuarioId,
      atendimentoId: atendimentoId,
      ultimaCorrecao: _ultimaCorrecao,
      decisoesFalharam: details != null && details?.decisoes == null,
    );
  }
}

/// Exames e documentos anexados no atendimento da ficha, só para leitura.
class _DocumentosAba extends StatelessWidget {
  const _DocumentosAba({required this.info});

  final _Info info;

  @override
  Widget build(BuildContext context) {
    final prontuarioId = info.paciente['prontuario_id'];
    final atendimentoId = info.data['atendimento_id'];
    return AppCard(
      title: 'Documentos e exames',
      child: prontuarioId is int && atendimentoId is int
          ? DocumentosDaFicha(
              prontuarioId: prontuarioId,
              atendimentoId: atendimentoId,
              editavel: false,
              modeloProprio: true,
            )
          : const _TextoApoio(
              'Esta ficha não informa o prontuário do paciente.',
            ),
    );
  }
}

/// Mudanças de status da ficha, com as observações de cada decisão.
class _HistoricoCard extends StatelessWidget {
  const _HistoricoCard({required this.details, this.alunoInativoId});

  final FichaDetalhesModel? details;
  final int? alunoInativoId;

  @override
  Widget build(BuildContext context) {
    final historico = details?.historico;
    final decisoes = details?.decisoes;
    if (details == null) return const AppListSkeleton(itemCount: 2);
    final itens = montarHistorico(
      historico ?? const [],
      decisoes ?? const [],
      alunoInativoId: alunoInativoId,
    );
    return AppCard(
      title: 'Histórico da ficha',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.lg,
        children: [
          if (historico == null)
            const _TextoApoio('Histórico indisponível no momento.')
          else if (historico.isEmpty)
            const _TextoApoio('Nenhuma movimentação registrada.'),
          if (itens.isNotEmpty)
            ListaHistoricoFicha(itens, completo: historico?.isNotEmpty == true),
          if (decisoes == null)
            const _TextoApoio('Observações indisponíveis no momento.'),
        ],
      ),
    );
  }
}

/// Última decisão, nas fichas que só podem ser lidas.
class _ResumoDecisao extends StatelessWidget {
  const _ResumoDecisao({required this.decisoes});

  final List<DecisaoRegistradaModel>? decisoes;

  @override
  Widget build(BuildContext context) {
    final ultima = decisoes?.lastOrNull;
    return AppCard(
      title: 'Última decisão',
      child: ultima == null
          ? const _TextoApoio('Nenhuma decisão para exibir.')
          : AppHistoryItem(
              title: ultima.titulo,
              meta: autorEData(ultima.professorNome, ultima.criadoEm),
              comment: ultima.observacao,
            ),
    );
  }
}

class _TextoApoio extends StatelessWidget {
  const _TextoApoio(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) => Text(
    texto,
    style: Theme.of(
      context,
    ).textTheme.bodyMedium!.copyWith(color: context.brand.textSecondary),
  );
}
