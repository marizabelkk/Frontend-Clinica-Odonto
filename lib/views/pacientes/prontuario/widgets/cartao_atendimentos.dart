part of '../prontuario_view.dart';

typedef _AbrirFicha =
    void Function(Map<String, dynamic> item, {required bool editar});

/// Lista de atendimentos ou de avaliações iniciais.
class _CartaoAtendimentos extends StatelessWidget {
  const _CartaoAtendimentos({
    required this.titulo,
    required this.itens,
    required this.avaliacao,
    required this.usuario,
    required this.verMais,
    required this.onVerMais,
    required this.botao,
    required this.onAbrirFicha,
    required this.onExcluir,
    required this.onCancelarEnvio,
  });

  final String titulo, verMais;
  final List<Map<String, dynamic>> itens;
  final bool avaliacao;
  final UsuarioModel? usuario;
  final VoidCallback? onVerMais;
  final Widget? botao;
  final _AbrirFicha onAbrirFicha;
  final ValueChanged<Map<String, dynamic>> onExcluir, onCancelarEnvio;

  @override
  Widget build(BuildContext context) => AppCard(
    title: titulo,
    actionLabel: verMais,
    onAction: onVerMais,
    padding: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (itens.isEmpty)
          AppEmptyState(
            icon: Icons.assignment_outlined,
            title: avaliacao
                ? 'Nenhuma avaliação de Semiologia'
                : 'Nenhum atendimento',
            message: avaliacao
                ? 'As avaliações iniciais deste paciente aparecem aqui.'
                : 'Os atendimentos registrados aparecem aqui.',
          )
        else
          _linhas(),
        if (botao != null) ...[
          const Divider(),
          Padding(padding: const EdgeInsets.all(AppSpacing.lg), child: botao),
        ],
      ],
    ),
  );

  Widget _linhas() {
    final perfil = usuario?.perfil;
    final aluno = perfil == PerfilUsuario.aluno;
    final revisor =
        perfil == PerfilUsuario.professor || perfil == PerfilUsuario.admin;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, item) in itens.indexed) ...[
          if (i > 0) const Divider(),
          Builder(
            builder: (context) {
              final meu = usuario?.id != null && item.alunoId == usuario!.id;
              return _LinhaAtendimento(
                item: item,
                avaliacao: avaliacao,
                podeGerenciar: aluno && meu,
                podeVer:
                    revisor || item.statusFicha == StatusFicha.aprovada || meu,
                onAbrir: ({required editar}) =>
                    onAbrirFicha(item, editar: editar),
                onExcluir: () => onExcluir(item),
                onCancelarEnvio: () => onCancelarEnvio(item),
              );
            },
          ),
        ],
      ],
    );
  }
}
