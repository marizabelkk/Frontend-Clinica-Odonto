part of '../meus_atendimentos_view.dart';

// A lista de pacientes pode falhar; o atendimento já traz o nome.
String? _paciente(MeuAtendimentoModel item) =>
    item.paciente?.nomeCompleto ?? item.atendimento.pacienteNome;

String _nome(MeuAtendimentoModel item) =>
    _paciente(item) ?? 'Atendimento #${item.atendimento.id}';

String _prontuario(MeuAtendimentoModel item) =>
    formatarProntuario(item.atendimento.prontuarioId);

bool _encontrado(MeuAtendimentoModel item, String texto) {
  final busca = texto.trim().toLowerCase();
  if (busca.isEmpty) return true;
  bool contem(String? valor) => valor?.toLowerCase().contains(busca) ?? false;
  if (contem(_paciente(item)) ||
      contem(item.atendimento.especialidadeNome) ||
      // A hora pode ser digitada com "às", "·" ou só espaço.
      dataAtendimento(item).toLowerCase().contains(
        busca.replaceFirstMapped(
          RegExp(r'^(\S+/\d{4})\s+(?:às\s+|·\s+)?'),
          (m) => '${m[1]} · ',
        ),
      ) ||
      contem(_prontuario(item)) ||
      item.atendimento.id.toString() == busca) {
    return true;
  }
  // CPF com ou sem pontos.
  final cpf = item.paciente?.cpf;
  if (cpf == null || !RegExp(r'^\d[\d.\-]*$').hasMatch(busca)) return false;
  String numeros(String valor) => valor.replaceAll(RegExp(r'\D'), '');
  return numeros(cpf).contains(numeros(busca));
}

/// Tabela no desktop; lista nas telas menores.
class _TabelaAtendimentos extends StatelessWidget {
  const _TabelaAtendimentos({
    required this.itens,
    required this.onAbrir,
    required this.acao,
    required this.corrigir,
    required this.menu,
  });

  final List<MeuAtendimentoModel> itens;
  final ValueChanged<MeuAtendimentoModel> onAbrir;
  final Widget? Function(MeuAtendimentoModel item) acao, corrigir;
  final List<AppMenuAction> Function(MeuAtendimentoModel item) menu;

  @override
  Widget build(BuildContext context) => AppDataTable<MeuAtendimentoModel>(
    items: itens,
    embedded: true,
    minTableWidth: 900,
    onRowTap: onAbrir,
    rowDetail: (_, item) => _observacao(item),
    columns: [
      AppDataColumn(
        label: 'Paciente',
        flex: 5,
        cell: (_, item) => AppNameCell(_nome(item)),
      ),
      AppDataColumn(
        label: 'Tipo de ficha',
        flex: 3,
        cell: (_, item) => Text(tipoAtendimento(item)),
      ),
      AppDataColumn(
        label: 'Data',
        flex: 3,
        cell: (_, item) => Text(dataAtendimento(item)),
      ),
      AppDataColumn(
        label: 'Prontuário',
        flex: 2,
        cell: (_, item) => Text(_prontuario(item)),
      ),
      AppDataColumn(
        label: 'Status',
        flex: 4,
        cell: (_, item) => switch (item.status?.visual) {
          null => const Text('Sem ficha'),
          final status => AppStatusCell(
            status,
            subtitle: _decisao(item)?.porQuem,
          ),
        },
      ),
      AppDataColumn(
        label: 'Ações',
        flex: 4,
        alignEnd: true,
        cell: (_, item) {
          final acoes = menu(item);
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (corrigir(item) case final botao?)
                Flexible(child: botao)
              else
                ?acao(item),
              if (acoes.isNotEmpty) AppMoreMenu(acoes),
            ],
          );
        },
      ),
    ],
    listItemBuilder: (_, item) {
      final status = item.status?.visual;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppListItem(
            title: _nome(item),
            line1: status == null
                ? '${tipoAtendimento(item)} · Sem ficha'
                : tipoAtendimento(item),
            line2: [
              '${dataAtendimento(item)} · Prontuário ${_prontuario(item)}',
              ?_decisao(item)?.resumo,
            ].join('\n'),
            status: status,
            action: acao(item),
            textAction: corrigir(item),
            menu: menu(item),
            onTap: () => onAbrir(item),
          ),
          ?_observacao(item),
        ],
      );
    },
  );

  static String _textoObservacao(MeuAtendimentoModel item) =>
      item.atendimento.observacaoCorrecao?.trim() ?? '';

  /// Com observação, o nome já aparece no aviso.
  static DecisaoRegistradaModel? _decisao(MeuAtendimentoModel item) =>
      _textoObservacao(item).isEmpty ? item.atendimento.ultimaDecisao : null;

  static Widget? _observacao(MeuAtendimentoModel item) {
    final texto = _textoObservacao(item);
    if (texto.isEmpty) return null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: AppNotice(
        title: tituloObservacao(item.atendimento.ultimaDecisao),
        message: texto,
      ),
    );
  }
}
