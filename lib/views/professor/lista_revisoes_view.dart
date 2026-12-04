import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/api_date.dart';
import '../../core/utils/paciente_formato.dart';
import '../../models/professor_ficha_model.dart';
import '../../ui/components/components.dart';
import '../../view_models/professor_view_model.dart';
import 'abrir_ficha.dart';

/// Lista de uma aba da tela Revisões.
class ListaRevisoesView extends StatefulWidget {
  const ListaRevisoesView({
    required this.status,
    this.coordenacao = false,
    super.key,
  });

  final FichaStatus status;

  /// Aprovadas ou anuladas, com busca.
  final bool coordenacao;

  @override
  State<ListaRevisoesView> createState() => _ListaRevisoesViewState();
}

class _ListaRevisoesViewState extends State<ListaRevisoesView> {
  static const _porVez = 50;

  final _busca = TextEditingController();
  String? _tipo;
  bool _antigasPrimeiro = true;
  int _limite = _porVez;

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  void _abrir(ProfessorFichaModel f) => abrirFicha(
    context,
    f,
    aoVoltar: widget.coordenacao ? _recarregarCoordenacao : null,
  );

  bool _encontrada(ProfessorFichaModel f) {
    final busca = _busca.text.trim().toLowerCase();
    if (busca.isEmpty) return true;
    final numeros = busca.replaceAll(RegExp(r'[.\-]'), '');
    return [
          f.pacienteNome,
          f.alunoNome,
          f.alunoMatricula,
          f.ultimaDecisao?.professorNome,
        ].any((c) => c?.toLowerCase().contains(busca) ?? false) ||
        (numeros.isNotEmpty &&
            (f.pacienteCpf ?? '')
                .replaceAll(RegExp(r'\D'), '')
                .contains(numeros));
  }

  bool get _pendentes => widget.status == FichaStatus.aguardando;
  bool get _aprovadas => widget.status == FichaStatus.aprovada;
  bool get _anuladas => widget.status == FichaStatus.anulada;

  Future<void> _recarregarCoordenacao() {
    final model = context.read<ProfessorViewModel>();
    return _anuladas ? model.loadAnuladas() : model.loadApproved();
  }

  /// Quem decidiu; nas anuladas, quem anulou.
  String? _porQuem(ProfessorFichaModel f) => _anuladas
      ? switch (f.anulacao?.anuladaPor) {
          final nome? => 'Por $nome',
          null => null,
        }
      : f.ultimaDecisao?.porQuem;

  String? _resumo(ProfessorFichaModel f) => _anuladas
      ? 'Motivo: ${f.anulacao?.motivo ?? 'não informado'}'
      : f.ultimaDecisao?.resumo;

  String get _vazio => switch (widget.status) {
    FichaStatus.aprovada => 'Nenhuma ficha aprovada.',
    FichaStatus.anulada => 'Nenhuma ficha anulada.',
    FichaStatus.correcao => 'Nenhuma ficha devolvida para correção.',
    _ => 'Não há fichas aguardando aprovação.',
  };

  String _dataTexto(ProfessorFichaModel f) {
    final data = _anuladas
        ? f.anulacao?.anuladaEm
        : _aprovadas
        ? f.aprovadaEm
        : f.enviadaEm;
    return data == null ? '—' : formatarDataHora(data);
  }

  String? _espera(ProfessorFichaModel f) =>
      _pendentes ? tempoPendente(f.enviadaEm, DateTime.now()) : null;

  Widget _botao(ProfessorFichaModel f) => FilledButton.tonal(
    onPressed: () => _abrir(f),
    style: FilledButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
    ),
    child: Text(_pendentes ? 'Revisar' : 'Visualizar'),
  );

  List<ProfessorFichaModel> _filtrar(
    List<ProfessorFichaModel> todas,
    String? tipo,
  ) {
    if (!_pendentes) return todas.where(_encontrada).toList();
    return todas.where((f) => tipo == null || f.tipoLabel == tipo).toList()
      ..sort((a, b) {
        final da = a.enviadaEm, db = b.enviadaEm;
        if (da == null || db == null) {
          return (da == null ? 1 : 0) - (db == null ? 1 : 0);
        }
        return _antigasPrimeiro ? da.compareTo(db) : db.compareTo(da);
      });
  }

  List<Widget> _filtros(List<ProfessorFichaModel> todas, String? tipo) {
    if (!_pendentes) return const [];
    final contagem = <String, int>{};
    for (final f in todas) {
      contagem.update(f.tipoLabel, (n) => n + 1, ifAbsent: () => 1);
    }
    final tipos = contagem.keys.toList()
      ..sort((a, b) => contagem[b]!.compareTo(contagem[a]!));
    Widget chip(String? valor, String rotulo) => ChoiceChip(
      label: Text(rotulo),
      selected: tipo == valor,
      onSelected: (_) => setState(() {
        _tipo = valor;
        _limite = _porVez;
      }),
    );
    return [
      chip(null, 'Todas (${todas.length})'),
      for (final t in tipos) chip(t, '$t (${contagem[t]})'),
      AppSortMenu<bool>(
        value: _antigasPrimeiro,
        options: const {
          true: 'Mais antigas primeiro',
          false: 'Mais recentes primeiro',
        },
        onChanged: (valor) => setState(() => _antigasPrimeiro = valor),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ProfessorViewModel>();
    final dados = switch (widget.status) {
      FichaStatus.aprovada => model.approved,
      FichaStatus.anulada => model.anuladas,
      FichaStatus.correcao => model.returned,
      _ => model.pending,
    };
    final todas = dados ?? const <ProfessorFichaModel>[];
    // O tipo escolhido pode sumir depois de uma decisão.
    final tipo = todas.any((f) => f.tipoLabel == _tipo) ? _tipo : null;
    final fichas = _filtrar(todas, tipo);
    final carregando =
        (_pendentes ? model.isLoading : model.isLoadingOverview) &&
        todas.isEmpty;
    final erro = _pendentes
        ? model.errorMessage
        : model.overviewError ??
              (dados == null ? 'Não foi possível carregar os dados.' : null);
    final recarregar = widget.coordenacao
        ? _recarregarCoordenacao
        : _pendentes
        ? model.loadPending
        : model.loadOverview;

    return RefreshIndicator(
      onRefresh: recarregar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(
          context.isExpanded ? AppSpacing.pageExpanded : AppSpacing.pageCompact,
        ),
        children: [
          AppPageBody(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!carregando && erro != null) ...[
                  AppErrorState(title: erro, onRetry: recarregar),
                  const SizedBox(height: AppSpacing.lg),
                ],
                if (_anuladas && model.anuladasIndisponivel)
                  const AppNotice(
                    title: 'Ainda não disponível',
                    message:
                        'O servidor ainda não reconhece fichas anuladas. '
                        'Quando reconhecer, elas aparecem aqui.',
                  )
                else if (carregando)
                  const AppListSkeleton()
                else if (fichas.isNotEmpty ||
                    (widget.coordenacao && todas.isNotEmpty)) ...[
                  _tabela(fichas, _filtros(todas, tipo)),
                  if (fichas.isEmpty)
                    const AppEmptyState(
                      icon: Icons.search_off,
                      title: 'Nenhuma ficha encontrada.',
                      message: 'Confira a busca.',
                    ),
                ] else if (erro == null)
                  AppEmptyState(icon: Icons.task_alt, title: _vazio),
                if (fichas.length > _limite)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.md),
                    child: TextButton(
                      onPressed: () => setState(() => _limite += _porVez),
                      child: const Text('Mostrar mais'),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabela(List<ProfessorFichaModel> fichas, List<Widget> filtros) {
    final secundario = Theme.of(
      context,
    ).textTheme.bodySmall!.copyWith(color: context.brand.textSecondary);
    Widget duasLinhas(String texto, String? extra) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(texto),
          if (extra != null) Text(extra, style: secundario),
        ],
      ),
    );
    return AppDataTable<ProfessorFichaModel>(
      items: fichas.take(_limite).toList(),
      filters: filtros,
      minTableWidth: 900,
      search: widget.coordenacao
          ? AppSearchField(
              controller: _busca,
              hint: 'Buscar por paciente, CPF, aluno, matrícula ou professor',
              onChanged: (_) => setState(() => _limite = _porVez),
            )
          : null,
      onRowTap: _abrir,
      columns: [
        AppDataColumn(
          label: 'Paciente',
          flex: 5,
          cell: (_, f) => AppNameCell(
            f.pacienteNome,
            subtitle: 'CPF ${mascararCpf(f.pacienteCpf)}',
          ),
        ),
        AppDataColumn(
          label: 'Tipo de ficha',
          flex: 3,
          cell: (_, f) => Text(f.tipoLabel),
        ),
        AppDataColumn(
          label: 'Aluno responsável',
          flex: 4,
          cell: (_, f) => duasLinhas(f.alunoRotulo, f.alunoMatricula),
        ),
        AppDataColumn(
          label: _anuladas
              ? 'Anulada em'
              : _aprovadas
              ? 'Aprovada em'
              : 'Enviada em',
          flex: 4,
          cell: (_, f) => duasLinhas(_dataTexto(f), _espera(f)),
        ),
        AppDataColumn(
          label: 'Status',
          flex: 5,
          cell: (_, f) => AppStatusCell(widget.status, subtitle: _porQuem(f)),
        ),
        AppDataColumn(
          label: 'Ação',
          flex: 4,
          alignEnd: true,
          cell: (_, f) => _botao(f),
        ),
      ],
      listItemBuilder: (context, f) => AppListItem(
        title: f.pacienteNome,
        line1: f.tipoLabel,
        line2: [
          '${f.alunoRotulo} · ${_dataTexto(f)}',
          ?_espera(f),
          ?_resumo(f),
        ].join('\n'),
        status: widget.status,
        // No celular a linha inteira já abre a ficha.
        action: context.isCompact ? null : _botao(f),
        onTap: () => _abrir(f),
        asCard: true,
      ),
    );
  }
}

/// Há quanto tempo a ficha espera pela revisão.
String? tempoPendente(DateTime? enviadaEm, DateTime agora) {
  if (enviadaEm == null) return null;
  final espera = agora.difference(enviadaEm);
  if (espera.inHours < 1) return 'Enviada agora há pouco';
  final (n, unidade) = espera.inDays >= 1
      ? (espera.inDays, 'dia')
      : (espera.inHours, 'hora');
  return 'Pendente há $n $unidade${n == 1 ? '' : 's'}';
}
