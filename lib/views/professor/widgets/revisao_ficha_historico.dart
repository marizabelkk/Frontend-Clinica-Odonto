part of '../revisar_fichas_view.dart';

/// Cartão base das abas e do painel de leitura da revisão.
class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.p,
    required this.title,
    required this.children,
  });

  final _P p;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: p.card,
      border: Border.all(color: p.line),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    ),
  );
}

class _OdontogramCard extends StatelessWidget {
  const _OdontogramCard({required this.p, required this.info});

  final _P p;
  final _Info info;

  @override
  Widget build(BuildContext context) {
    final prontuarioId = info.paciente['prontuario_id'];
    return _ReviewCard(
      p: p,
      title: 'Odontograma',
      children: [
        Text(
          prontuarioId is int
              ? 'Consulte o mapa odontológico e os registros do prontuário.'
              : 'Esta ficha não informa o prontuário do paciente.',
          style: TextStyle(color: p.muted),
        ),
        if (prontuarioId is int) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => OdontogramaView(
                  prontuarioId: prontuarioId,
                  pacienteNome: info.nome,
                ),
              ),
            ),
            icon: const Icon(Icons.grid_view_rounded),
            label: const Text('Abrir odontograma'),
          ),
        ],
      ],
    );
  }
}

/// Mudanças de status da ficha, com as observações de cada decisão.
class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.p,
    required this.history,
    required this.decisions,
  });

  final _P p;
  final List<HistoricoFichaModel>? history;
  final List<DecisaoRegistradaModel>? decisions;

  @override
  Widget build(BuildContext context) {
    final entries = history;
    return _ReviewCard(
      p: p,
      title: 'Histórico da ficha',
      children: [
        if (entries == null)
          Text('Histórico indisponível no momento.', style: TextStyle(color: p.muted))
        else if (entries.isEmpty)
          Text('Nenhuma movimentação registrada.', style: TextStyle(color: p.muted))
        else
          for (final entry in entries.reversed)
            _TimelineEntry(
              p: p,
              title: statusFichaLabel(entry.statusNovo),
              author: entry.usuarioNome,
              date: entry.criadoEm,
            ),
        for (final decision in decisions ?? const <DecisaoRegistradaModel>[])
          if (decision.observacao?.isNotEmpty == true)
            _TimelineEntry(
              p: p,
              title: 'Observação: ${decision.observacao}',
              author: decision.professorNome,
              date: decision.criadoEm,
            ),
      ],
    );
  }
}

class _TimelineEntry extends StatelessWidget {
  const _TimelineEntry({
    required this.p,
    required this.title,
    this.author,
    this.date,
  });

  final _P p;
  final String title;
  final String? author;
  final DateTime? date;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          [?author, if (date != null) formatarDataHora(date!)].join(' · '),
          style: TextStyle(color: p.muted, fontSize: 12),
        ),
      ],
    ),
  );
}

/// Painel de leitura para fichas que não estão aguardando decisão.
class _ReviewSummaryPanel extends StatelessWidget {
  const _ReviewSummaryPanel({
    required this.p,
    required this.status,
    required this.decisions,
  });

  final _P p;
  final String status;
  final List<DecisaoRegistradaModel>? decisions;

  @override
  Widget build(BuildContext context) {
    final last = decisions == null || decisions!.isEmpty
        ? null
        : decisions!.last;
    return _ReviewCard(
      p: p,
      title: 'Status da ficha: $status',
      children: [
        if (last == null)
          Text('Nenhuma decisão para exibir.', style: TextStyle(color: p.muted))
        else
          _TimelineEntry(
            p: p,
            title: last.observacao?.isNotEmpty == true
                ? last.observacao!
                : statusFichaLabel(last.decisao),
            author: last.professorNome,
            date: last.criadoEm,
          ),
        OutlinedButton(
          onPressed: () => Navigator.of(context).maybePop(),
          child: const Text('Voltar'),
        ),
      ],
    );
  }
}
