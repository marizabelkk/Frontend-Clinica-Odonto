part of '../revisar_fichas_view.dart';

class _OdontogramaCard extends StatelessWidget {
  const _OdontogramaCard({required this.info});

  final _Info info;

  @override
  Widget build(BuildContext context) {
    final prontuarioId = info.paciente['prontuario_id'];
    return AppCard(
      title: 'Odontograma',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _TextoApoio(
            prontuarioId is int
                ? 'Consulte o mapa odontológico e os registros do prontuário.'
                : 'Esta ficha não informa o prontuário do paciente.',
          ),
          if (prontuarioId is int) ...[
            const SizedBox(height: AppSpacing.lg),
            FilledButton.tonal(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => OdontogramaView(
                    prontuarioId: prontuarioId,
                    pacienteNome: info.nome,
                  ),
                ),
              ),
              child: const Text('Abrir odontograma'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Mudanças de status da ficha, com as observações de cada decisão.
class _HistoricoCard extends StatelessWidget {
  const _HistoricoCard({required this.details});

  final FichaDetalhesModel? details;

  @override
  Widget build(BuildContext context) {
    final historico = details?.historico;
    if (details == null) return const AppListSkeleton(itemCount: 2);
    return AppCard(
      title: 'Histórico da ficha',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.lg,
        children: [
          if (historico == null)
            const _TextoApoio('Histórico indisponível no momento.')
          else if (historico.isEmpty)
            const _TextoApoio('Nenhuma movimentação registrada.')
          else
            for (final item in historico.reversed)
              _Movimentacao(
                titulo: statusFichaLabel(item.statusNovo),
                autor: item.usuarioNome,
                data: item.criadoEm,
              ),
          for (final decisao
              in details?.decisoes ?? const <DecisaoRegistradaModel>[])
            if (decisao.observacao?.isNotEmpty == true)
              _Movimentacao(
                titulo: 'Comentário: ${decisao.observacao}',
                autor: decisao.professorNome,
                data: decisao.criadoEm,
              ),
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
          : _Movimentacao(
              titulo: ultima.observacao?.isNotEmpty == true
                  ? ultima.observacao!
                  : statusFichaLabel(ultima.decisao),
              autor: ultima.professorNome,
              data: ultima.criadoEm,
            ),
    );
  }
}

class _Movimentacao extends StatelessWidget {
  const _Movimentacao({required this.titulo, this.autor, this.data});

  final String titulo;
  final String? autor;
  final DateTime? data;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final rodape = [
      ?autor,
      if (data != null) formatarDataHora(data!),
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: text.bodyLarge),
        if (rodape.isNotEmpty)
          Text(
            rodape,
            style: text.bodySmall!.copyWith(color: context.brand.textSecondary),
          ),
      ],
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
