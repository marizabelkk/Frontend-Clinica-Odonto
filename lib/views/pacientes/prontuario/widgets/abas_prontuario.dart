part of '../prontuario_view.dart';

/// Cartão do paciente e abas do prontuário.
class _AbasProntuario extends StatelessWidget {
  const _AbasProntuario({
    required this.prontuario,
    required this.abas,
    required this.onEditar,
    required this.onAtualizar,
    required this.onMudarClinico,
    required this.onNovoAtendimento,
    required this.onNovaAvaliacao,
    required this.onAbrirFicha,
    required this.onExcluir,
    required this.onCancelarEnvio,
  });

  static const _abaAvaliacao = 1;
  static const _abaAtendimentos = 2;
  static const _abaOdontogramas = 3;
  static const _abaDocumentos = 4;

  final ProntuarioModel prontuario;
  final TabController abas;
  final VoidCallback onEditar, onAtualizar, onNovoAtendimento;
  final Future<void> Function() onMudarClinico;

  /// Null enquanto a avaliação é criada.
  final VoidCallback? onNovaAvaliacao;
  final _AbrirFicha onAbrirFicha;
  final ValueChanged<Map<String, dynamic>> onExcluir, onCancelarEnvio;

  @override
  Widget build(BuildContext context) {
    final usuario = context.watch<AutenticacaoViewModel>().usuario;
    final perfil = usuario?.perfil;
    final professor = perfil?.revisaFichas ?? false;
    final aluno = perfil == PerfilUsuario.aluno;
    final revisor = professor || perfil == PerfilUsuario.admin;
    final paciente = prontuario.paciente;
    // Rascunho é só do aluno: o professor vê o que foi enviado.
    final atendimentos = professor
        ? prontuario.atendimentos
              .where((item) => item.statusFicha != StatusFicha.rascunho)
              .toList()
        : prontuario.atendimentos;
    final avaliacoes = atendimentos.where((item) => item.ehSemiologia).toList();

    Widget cartao({
      required String titulo,
      required List<Map<String, dynamic>> itens,
      required bool avaliacao,
      String verMais = '',
      VoidCallback? onVerMais,
      Widget? botao,
    }) => _CartaoAtendimentos(
      titulo: titulo,
      itens: itens,
      avaliacao: avaliacao,
      usuario: usuario,
      verMais: verMais,
      onVerMais: onVerMais,
      botao: botao,
      onAbrirFicha: onAbrirFicha,
      onExcluir: onExcluir,
      onCancelarEnvio: onCancelarEnvio,
    );

    final novoAtendimento = aluno
        ? OutlinedButton.icon(
            onPressed: onNovoAtendimento,
            icon: const Icon(Icons.add, size: 20),
            label: const Text('Novo atendimento'),
          )
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CartaoPaciente(
          prontuario: prontuario,
          onEditar: professor ? null : onEditar,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppTabBar(
          controller: abas,
          tabs: const [
            AppTab.icon(
              'Resumo',
              icon: Icons.view_agenda_outlined,
              activeIcon: Icons.view_agenda,
            ),
            AppTab.icon(
              'Avaliação inicial',
              icon: Icons.assignment_outlined,
              activeIcon: Icons.assignment,
            ),
            AppTab.icon(
              'Atendimentos',
              icon: Icons.medical_services_outlined,
              activeIcon: Icons.medical_services,
            ),
            AppTab.icon(
              'Odontogramas',
              icon: Icons.window_outlined,
              activeIcon: Icons.window,
            ),
            AppTab.icon(
              'Documentos',
              icon: Icons.folder_outlined,
              activeIcon: Icons.folder,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        ...switch (abas.index) {
          _abaAvaliacao => [
            cartao(
              titulo: 'Avaliações de Semiologia',
              itens: avaliacoes,
              avaliacao: true,
              botao: aluno
                  ? OutlinedButton.icon(
                      onPressed: onNovaAvaliacao,
                      icon: const Icon(Icons.add, size: 20),
                      label: const Text('Nova avaliação inicial'),
                    )
                  : null,
            ),
          ],
          _abaAtendimentos => [
            cartao(
              titulo: 'Histórico de atendimentos',
              itens: atendimentos,
              avaliacao: false,
              botao: novoAtendimento,
            ),
          ],
          0 => [
            _ResumoClinico(
              prontuario: prontuario,
              podeEditar: aluno,
              onAtualizar: onAtualizar,
              onMudar: onMudarClinico,
            ),
            const SizedBox(height: AppSpacing.lg),
            ResumoDocumentos(
              prontuarioId: prontuario.id,
              atendimentos: atendimentos,
              onVerTodos: () => abas.animateTo(_abaDocumentos),
            ),
            const SizedBox(height: AppSpacing.lg),
            cartao(
              titulo: 'Avaliação inicial (Semiologia)',
              itens: avaliacoes.take(1).toList(),
              avaliacao: true,
              verMais: 'Ver todas',
              onVerMais: () => abas.animateTo(_abaAvaliacao),
            ),
            const SizedBox(height: AppSpacing.lg),
            cartao(
              titulo: 'Histórico de atendimentos',
              itens: atendimentos.take(4).toList(),
              avaliacao: false,
              verMais: 'Ver todos',
              onVerMais: () => abas.animateTo(_abaAtendimentos),
              botao: novoAtendimento,
            ),
            const SizedBox(height: AppSpacing.lg),
            const AppNotice(
              title: 'Informações confidenciais',
              message: 'Acesso restrito a alunos e professores autorizados.',
            ),
          ],
          _abaOdontogramas => [
            _CartaoOdontogramas(paciente: paciente, pode: aluno || revisor),
          ],
          _ => [
            DocumentosDoProntuario(
              prontuarioId: prontuario.id,
              atendimentos: atendimentos,
            ),
          ],
        },
      ],
    );
  }
}
