import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/api_date.dart';
import '../../models/ficha_revisao_model.dart';
import '../../view_models/autenticacao_view_model.dart';
import '../../view_models/professor_view_model.dart';
import '../../widgets/botao_alternar_tema.dart';
import '../autenticacao/perfil_navegacao.dart';
import '../pacientes/prontuario/prontuario_view.dart';
import 'navegacao_professor.dart';
import 'revisar_fichas_view.dart';
import 'widgets/menu_lateral_professor.dart';

enum SecaoProfessor {
  aprovadas(
    'Aprovadas',
    'Fichas aprovadas',
    'Nenhuma ficha aprovada.',
    Icons.check_circle_outline,
  ),
  devolvidas(
    'Devolvidas',
    'Fichas devolvidas para correção',
    'Nenhuma ficha devolvida para correção.',
    Icons.reply_outlined,
  ),
  atendimentos(
    'Atendimentos',
    'Atendimentos da clínica',
    'Nenhum atendimento registrado.',
    Icons.assignment_turned_in_outlined,
  );

  const SecaoProfessor(this.menu, this.titulo, this.vazio, this.icone);

  final String menu;
  final String titulo;
  final String vazio;
  final IconData icone;
}

/// Linha genérica das listas do professor.
class _Item {
  const _Item({
    required this.titulo,
    required this.descricao,
    required this.abrir,
    this.etiqueta,
    this.data,
  });

  final String titulo;
  final String descricao;
  final String? etiqueta;
  final DateTime? data;
  final VoidCallback? abrir;
}

/// Fichas aprovadas, fichas devolvidas e atendimentos, com dados da API.
class ListaProfessorView extends StatefulWidget {
  const ListaProfessorView({required this.secao, super.key});

  final SecaoProfessor secao;

  @override
  State<ListaProfessorView> createState() => _ListaProfessorViewState();
}

class _ListaProfessorViewState extends State<ListaProfessorView>
    with EstadoMenuProfessor {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _carregar();
    });
  }

  Future<void> _carregar() {
    final model = context.read<ProfessorViewModel>();
    return widget.secao == SecaoProfessor.atendimentos
        ? model.loadAttendances()
        : model.loadOverview();
  }

  Future<void> _revisar(int fichaId) async {
    final model = context.read<ProfessorViewModel>();
    final carregada = await model.loadFicha(fichaId);
    if (!mounted) return;
    if (!carregada) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(model.errorMessage ?? 'Não foi possível abrir a ficha.'),
        ),
      );
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const RevisarFichasView()),
    );
    if (mounted) await _carregar();
  }

  void _abrirProntuario(int pacienteId) => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => ProntuarioView(pacienteId: pacienteId),
    ),
  );

  List<_Item>? _itens(ProfessorViewModel model) {
    if (widget.secao == SecaoProfessor.atendimentos) {
      return model.attendances?.map((a) {
        final fichaId = a.fichaId;
        final pacienteId = a.pacienteId;
        return _Item(
          titulo: a.pacienteNome ?? 'Atendimento #${a.id}',
          descricao:
              '${a.especialidadeNome ?? 'Atendimento'} · Aluno: ${a.alunoNome ?? '—'}',
          etiqueta: statusFichaLabel(a.status?.apiValue),
          data: a.iniciadoEm,
          abrir: fichaId != null
              ? () => _revisar(fichaId)
              : pacienteId != null
              ? () => _abrirProntuario(pacienteId)
              : null,
        );
      }).toList();
    }
    final aprovadas = widget.secao == SecaoProfessor.aprovadas;
    final fichas = aprovadas ? model.approved : model.returned;
    return fichas
        ?.map(
          (ficha) => _Item(
            titulo: ficha.pacienteNome,
            descricao: '${ficha.tipoLabel} · Aluno: ${ficha.alunoNome}',
            data: aprovadas ? ficha.aprovadaEm : ficha.enviadaEm,
            abrir: () => _revisar(ficha.id),
          ),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = Theme.of(context).colorScheme.onSurface;
    final muted = dark ? const Color(0xFFB9C7DD) : const Color(0xFF52647E);
    final line = dark ? const Color(0xFF263A56) : const Color(0xFFE1E5EB);
    final usuario = context.watch<AutenticacaoViewModel>().usuario;
    final model = context.watch<ProfessorViewModel>();
    final compact = MediaQuery.sizeOf(context).width < 760;

    return Scaffold(
      backgroundColor: dark ? AppTheme.darkBackground : const Color(0xFFF7F8FA),
      body: Row(
        children: [
          if (usuario != null)
            ValueListenableBuilder<bool>(
              valueListenable: menuRecolhido,
              builder: (context, recolhido, _) => MenuLateralProfessor(
                usuario: usuario,
                selecionado: widget.secao.menu,
                recolhido: recolhido,
                onSelecionar: (item) {
                  if (item != widget.secao.menu) {
                    navegarMenuProfessor(context, item);
                  }
                },
                onAlternar: () => menuRecolhido.value = !menuRecolhido.value,
                onSair: () => sairDaConta(context),
              ),
            ),
          Expanded(
            child: SafeArea(
              child: RefreshIndicator(
                onRefresh: _carregar,
                child: ListView(
                  padding: EdgeInsets.all(compact ? 12 : 28),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.secao.titulo,
                            style: TextStyle(
                              color: fg,
                              fontSize: compact ? 20 : 27,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.5,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Atualizar',
                          onPressed: _carregar,
                          icon: const Icon(Icons.refresh),
                        ),
                        const BotaoAlternarTema(),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      decoration: BoxDecoration(
                        color: dark ? AppTheme.darkSurface : Colors.white,
                        border: Border.all(color: line),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: _conteudo(model, fg, muted, line),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _conteudo(
    ProfessorViewModel model,
    Color fg,
    Color muted,
    Color line,
  ) {
    final itens = _itens(model);
    if (model.isLoadingOverview && itens == null) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (itens == null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(
              model.overviewError ?? 'Não foi possível carregar os dados.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted),
            ),
            TextButton.icon(
              onPressed: _carregar,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
    }
    if (itens.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(36),
        child: Column(
          children: [
            Icon(widget.secao.icone, size: 38, color: muted),
            const SizedBox(height: 8),
            Text(widget.secao.vazio, style: TextStyle(color: muted)),
          ],
        ),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < itens.length; i++) ...[
          if (i > 0) Divider(height: 1, color: line),
          Material(
            color: Colors.transparent,
            child: ListTile(
              leading: Icon(widget.secao.icone),
              title: Text(
                itens[i].titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: fg, fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                [
                  itens[i].descricao,
                  if (itens[i].data != null) formatarDataHora(itens[i].data!),
                  ?itens[i].etiqueta,
                ].join('\n'),
                style: TextStyle(color: muted, fontSize: 12),
              ),
              trailing: itens[i].abrir == null
                  ? null
                  : const Icon(Icons.chevron_right),
              onTap: itens[i].abrir,
            ),
          ),
        ],
      ],
    );
  }
}
