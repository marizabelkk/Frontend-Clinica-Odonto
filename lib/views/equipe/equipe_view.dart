import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../services/repositories/equipe_repository.dart';
import '../../ui/components/components.dart';
import '../../ui/shell/app_headers.dart';
import '../../ui/shell/app_shell_scope.dart';
import '../../ui/shell/botao_alternar_tema.dart';
import '../../view_models/equipe_view_model.dart';
import 'criar_conta_recepcao_dialog.dart';

/// Equipe da Responsável Técnica: alunos ativos e contas da Recepção.
class EquipeView extends StatefulWidget {
  const EquipeView({super.key});

  @override
  State<EquipeView> createState() => _EquipeViewState();
}

class _EquipeViewState extends State<EquipeView> with AppTabAware {
  final _busca = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _carregar();
    });
  }

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  // Contas podem ter sido criadas ou inativadas pela Coordenação.
  @override
  void onTabResumed() => _carregar();

  Future<void> _carregar() => context.read<EquipeViewModel>().load();

  Future<void> _criarConta() async {
    final criada = await criarContaRecepcao(context);
    if (criada && mounted) {
      showAppSnackBar(context, 'Conta da Recepção criada.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final expanded = context.isExpanded;
    final atualizar = IconButton(
      tooltip: 'Atualizar',
      onPressed: _carregar,
      color: expanded ? null : Colors.white,
      icon: const Icon(Icons.refresh),
    );
    final model = context.watch<EquipeViewModel>();
    return Scaffold(
      appBar: expanded
          ? AppTopBar(
              title: 'Equipe',
              themeButton: Row(
                mainAxisSize: MainAxisSize.min,
                children: [atualizar, const BotaoAlternarTema()],
              ),
            )
          : PageHeader(
              title: 'Equipe',
              subtitle: 'Alunos ativos e contas da Recepção',
              actions: [
                atualizar,
                if (!context.isCompact)
                  const BotaoAlternarTema(color: Colors.white),
              ],
            ),
      body: RefreshIndicator(
        onRefresh: _carregar,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: AppPageBody(
            child: LayoutBuilder(
              builder: (context, box) {
                final alunos = _alunos(model.alunos);
                final recepcao = _recepcao(model);
                if (box.maxWidth < 900) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.xl,
                    children: [alunos, recepcao],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.lg,
                  children: [
                    Expanded(flex: 7, child: alunos),
                    Expanded(flex: 5, child: recepcao),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _alunos(ListaEquipe lista) {
    final itens = lista.itens;
    final filtro = _busca.text.trim().toLowerCase();
    final visiveis = [
      for (final aluno in itens ?? const <MembroEquipeModel>[])
        if (filtro.isEmpty ||
            aluno.nome.toLowerCase().contains(filtro) ||
            (aluno.matricula ?? '').toLowerCase().contains(filtro))
          aluno,
    ];
    return AppCard(
      title: itens == null
          ? 'Alunos ativos'
          : 'Alunos ativos · ${itens.length}',
      child: _estado(
        lista,
        indisponivel:
            'O servidor ainda não libera a lista de alunos para a '
            'Responsável Técnica.',
        pronto: () => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            AppSearchField(
              controller: _busca,
              hint: 'Buscar aluno por nome ou matrícula',
              onChanged: (_) => setState(() {}),
            ),
            if (itens!.isEmpty)
              const AppEmptyState(
                icon: Icons.school_outlined,
                title: 'Nenhum aluno ativo no momento.',
              )
            else if (visiveis.isEmpty)
              const AppEmptyState(
                icon: Icons.search_off,
                title: 'Nenhum aluno encontrado.',
              )
            else
              _linhas([
                for (final aluno in visiveis)
                  AppListItem(
                    title: aluno.nome,
                    line1: 'Matrícula ${aluno.matricula ?? 'não informada'}',
                    line2: aluno.email,
                    icon: Icons.school_outlined,
                  ),
              ]),
          ],
        ),
      ),
    );
  }

  Widget _recepcao(EquipeViewModel model) {
    final lista = model.recepcao;
    final itens = lista.itens;
    return AppCard(
      title: 'Contas da Recepção',
      // Sem a lista liberada, criar também não está.
      actionLabel: 'Criar conta',
      onAction: lista.indisponivel ? null : _criarConta,
      child: _estado(
        lista,
        indisponivel:
            'O servidor ainda não libera as contas da Recepção para a '
            'Responsável Técnica. Peça à Coordenação para criar a conta.',
        pronto: () => itens!.isEmpty
            ? const AppEmptyState(
                icon: Icons.badge_outlined,
                title: 'Nenhuma conta da Recepção.',
              )
            : _linhas([
                for (final conta in itens)
                  AppListItem(
                    title: conta.nome,
                    line1: conta.email,
                    line2: switch (conta.ativo) {
                      false => 'Inativa',
                      true => 'Ativa',
                      null => null,
                    },
                    icon: Icons.badge_outlined,
                  ),
              ]),
      ),
    );
  }

  Widget _estado(
    ListaEquipe lista, {
    required String indisponivel,
    required Widget Function() pronto,
  }) {
    if (lista.indisponivel) {
      return AppNotice(title: 'Ainda não disponível', message: indisponivel);
    }
    if (lista.erro case final erro?) {
      return AppErrorState(title: erro, onRetry: _carregar);
    }
    if (lista.itens == null) return const AppListSkeleton(itemCount: 3);
    return pronto();
  }

  Widget _linhas(List<Widget> itens) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, item) in itens.indexed) ...[
        if (i > 0) const Divider(),
        item,
      ],
    ],
  );
}
