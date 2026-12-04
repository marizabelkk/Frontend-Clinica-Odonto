part of '../prontuario_view.dart';

extension on Map<String, dynamic> {
  int? get fichaId => this['ficha_id'] as int?;
  int? get atendimentoId => this['id'] as int?;
  int? get alunoId => this['aluno_id'] as int?;
  String? get especialidade => this['especialidade_nome'] as String?;

  bool get ehSemiologia =>
      especialidade?.toLowerCase().contains('semiologia') ?? false;

  StatusFicha? get statusFicha {
    for (final status in StatusFicha.values) {
      if (status.apiValue == this['status']) return status;
    }
    return null;
  }
}

class _LinhaAtendimento extends StatelessWidget {
  const _LinhaAtendimento({
    required this.item,
    required this.avaliacao,
    required this.podeGerenciar,
    required this.podeVer,
    required this.onAbrir,
    required this.onExcluir,
    required this.onCancelarEnvio,
  });

  final Map<String, dynamic> item;

  /// Na lista de avaliações iniciais, a data vem como "Realizada em".
  final bool avaliacao;

  /// Só o aluno dono do atendimento.
  final bool podeGerenciar;
  final bool podeVer;
  final void Function({required bool editar}) onAbrir;
  final VoidCallback onExcluir, onCancelarEnvio;

  @override
  Widget build(BuildContext context) {
    final inicio = parseApiDate(item['iniciado_em']);
    final data = inicio == null
        ? 'Data não informada'
        : formatarDataHora(inicio);
    final nomeAluno = item['aluno_nome'] as String?;
    final aluno = nomeAluno == null
        ? null
        : nomeAlunoComSituacao(nomeAluno, alunoAtivoDe(item));
    final observacao = (item['observacao_correcao'] as String?)?.trim() ?? '';
    final decisao = DecisaoRegistradaModel.daFicha(item);
    final status = item.statusFicha;
    final temFicha = item.fichaId != null;
    final rascunho = status == StatusFicha.rascunho;
    final corrigir =
        podeGerenciar && temFicha && status == StatusFicha.correcaoSolicitada;
    final linha = AppListItem(
      icon: avaliacao
          ? Icons.assignment_outlined
          : Icons.medical_services_outlined,
      title: avaliacao
          ? 'Avaliação inicial'
          : item.especialidade ?? 'Atendimento',
      line1: aluno == null ? null : 'Aluno: $aluno',
      line2: [
        avaliacao ? 'Realizada em $data' : data,
        // Com observação, o nome já aparece no aviso.
        if (observacao.isEmpty) ?decisao?.resumo,
        if (status == StatusFicha.anulada)
          'Motivo da anulação: '
              '${AnulacaoModel.tentar(item['anulacao'])?.motivo ?? 'não informado'}',
      ].join('\n'),
      status: status?.visual,
      action: podeGerenciar && temFicha && rascunho
          ? IconButton(
              tooltip: 'Editar ficha',
              onPressed: () => onAbrir(editar: true),
              icon: const Icon(Icons.edit_outlined, size: 20),
            )
          : null,
      textAction: corrigir
          ? BotaoCorrigir(onPressed: () => onAbrir(editar: true))
          : null,
      menu: [
        if (corrigir)
          AppMenuAction('Visualizar ficha', () => onAbrir(editar: false)),
        if (podeGerenciar && status == StatusFicha.aguardandoAprovacao)
          AppMenuAction('Cancelar envio', onCancelarEnvio),
        if (podeGerenciar && (rascunho || !temFicha))
          AppMenuAction(
            rascunho ? 'Excluir rascunho' : 'Excluir atendimento',
            onExcluir,
            destructive: true,
          ),
      ],
      onTap: podeVer && temFicha ? () => onAbrir(editar: corrigir) : null,
    );
    if (observacao.isEmpty) return linha;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        linha,
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: AppNotice(
            title: tituloObservacao(decisao),
            message: observacao,
          ),
        ),
      ],
    );
  }
}
