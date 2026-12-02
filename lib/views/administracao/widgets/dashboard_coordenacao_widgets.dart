part of '../dashboard_coordenacao_view.dart';

// Cores de status dos indicadores.
const _corEmAndamento = Color(0xFF1E6FD9);
const _corConcluido = Color(0xFF24834A);
const _corNeutro = Color(0xFF6B7A90);
const _corAguardando = Color(0xFFB07800);
const _corCorrecao = Color(0xFFC96A12);

class _CabecalhoDashboard extends StatelessWidget {
  const _CabecalhoDashboard({
    required this.nome,
    required this.onRefresh,
    required this.onLogout,
  });

  final String nome;
  final VoidCallback onRefresh;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final compacto = MediaQuery.sizeOf(context).width < 600;
    final topo = MediaQuery.paddingOf(context).top;
    return SizedBox(
      height: topo + (compacto ? 190 : 220),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/brand_background.png',
            fit: BoxFit.cover,
            alignment: Alignment.center,
          ),
          ColoredBox(
            color: const Color(0xFF05285A).withValues(
              alpha: Theme.of(context).brightness == Brightness.dark
                  ? .82
                  : .72,
            ),
          ),
          Positioned(
            left: 18,
            right: 10,
            top: topo + 8,
            child: Row(
              children: [
                const Icon(
                  Icons.dashboard_outlined,
                  color: Colors.white,
                  size: 26,
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Atualizar dashboard',
                  onPressed: onRefresh,
                  color: Colors.white,
                  icon: const Icon(Icons.refresh),
                ),
                const BotaoAlternarTema(color: Colors.white),
                IconButton(
                  tooltip: 'Sair',
                  onPressed: onLogout,
                  color: Colors.white,
                  icon: const Icon(Icons.logout),
                ),
              ],
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Olá, $nome!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: compacto ? 27 : 34,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Coordenação · Dashboard das consultas',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .95),
                    fontSize: compacto ? 15 : 18,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Atuação de alunos e professores na clínica',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .86),
                    fontSize: compacto ? 13 : 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AlunoDesempenhoCard extends StatelessWidget {
  const _AlunoDesempenhoCard({required this.aluno});

  final DesempenhoAlunoModel aluno;

  @override
  Widget build(BuildContext context) {
    final fichas = aluno.fichas;
    final ultimo = aluno.ultimoAtendimentoEm;
    return _CartaoDesempenho(
      icone: Icons.school_outlined,
      titulo: aluno.nome,
      subtitulo: 'Matrícula: ${aluno.matricula ?? 'Não informada'}',
      rodape: ultimo == null
          ? 'Nenhum atendimento iniciado'
          : 'Último atendimento: ${formatarDataHora(ultimo)}',
      grupos: [
        _Grupo('Atendimentos', [
          _Indicador('Total', aluno.atendimentosTotal),
          _Indicador(
            'Em andamento',
            aluno.atendimentosEmAndamento,
            _corEmAndamento,
          ),
          _Indicador(
            'Finalizados',
            aluno.atendimentosFinalizados,
            _corConcluido,
          ),
        ]),
        _Grupo('Fichas', [
          _Indicador('Rascunho', fichas.rascunho, _corNeutro),
          _Indicador(
            'Aguardando aprovação',
            fichas.aguardandoAprovacao,
            _corAguardando,
          ),
          _Indicador(
            'Correção solicitada',
            fichas.correcaoSolicitada,
            _corCorrecao,
          ),
          _Indicador('Aprovadas', fichas.aprovada, _corConcluido),
        ]),
      ],
    );
  }
}

class _ProfessorDesempenhoCard extends StatelessWidget {
  const _ProfessorDesempenhoCard({required this.professor});

  final DesempenhoProfessorModel professor;

  @override
  Widget build(BuildContext context) {
    final ultima = professor.ultimaAvaliacaoEm;
    return _CartaoDesempenho(
      icone: Icons.person_outline,
      titulo: professor.nome,
      subtitulo: 'Professor',
      rodape: ultima == null
          ? 'Nenhuma ficha avaliada'
          : 'Última avaliação: ${formatarDataHora(ultima)}',
      grupos: [
        _Grupo('Avaliações de fichas', [
          _Indicador('Total', professor.avaliacoesTotal),
          _Indicador('Aprovadas', professor.fichasAprovadas, _corConcluido),
          _Indicador(
            'Correções solicitadas',
            professor.correcoesSolicitadas,
            _corCorrecao,
          ),
        ]),
      ],
    );
  }
}

class _Grupo {
  const _Grupo(this.titulo, this.indicadores);

  final String titulo;
  final List<_Indicador> indicadores;
}

class _Indicador {
  const _Indicador(this.rotulo, this.valor, [this.cor]);

  final String rotulo;
  final int valor;

  /// Null = cor padrão do tema (indicador neutro).
  final Color? cor;
}

class _CartaoDesempenho extends StatelessWidget {
  const _CartaoDesempenho({
    required this.icone,
    required this.titulo,
    required this.subtitulo,
    required this.rodape,
    required this.grupos,
  });

  final IconData icone;
  final String titulo;
  final String subtitulo;
  final String rodape;
  final List<_Grupo> grupos;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? AppTheme.darkText : AppTheme.navy;
    final muted = dark ? const Color(0xFFB9C7DD) : const Color(0xFF526987);
    return Card(
      color: dark ? AppTheme.darkSurface : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 21,
                  backgroundColor: dark
                      ? const Color(0xFF1B2A40)
                      : const Color(0xFFE7EDF8),
                  foregroundColor: dark ? AppTheme.gold : AppTheme.navy,
                  child: Icon(icone),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: fg,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            for (final grupo in grupos) ...[
              const SizedBox(height: 12),
              Text(
                grupo.titulo,
                style: TextStyle(
                  color: muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final indicador in grupo.indicadores)
                    _ChipIndicador(indicador: indicador, corPadrao: fg),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Text(rodape, style: TextStyle(color: muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _ChipIndicador extends StatelessWidget {
  const _ChipIndicador({required this.indicador, required this.corPadrao});

  final _Indicador indicador;
  final Color corPadrao;

  @override
  Widget build(BuildContext context) {
    final cor = indicador.cor ?? corPadrao;
    // A cor identifica o status; o texto usa a cor do tema para manter contraste.
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: cor.withValues(alpha: .6)),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '${indicador.valor}  ',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            TextSpan(text: indicador.rotulo),
          ],
        ),
        style: TextStyle(
          color: corPadrao,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
