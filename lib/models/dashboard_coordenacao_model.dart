import '../core/utils/api_date.dart';

export '../core/utils/api_date.dart' show parseApiDate;

/// Contagem de fichas do aluno por status do fluxo de aprovação.
class FichasPorStatusModel {
  const FichasPorStatusModel({
    this.rascunho = 0,
    this.aguardandoAprovacao = 0,
    this.correcaoSolicitada = 0,
    this.aprovada = 0,
  });

  final int rascunho;
  final int aguardandoAprovacao;
  final int correcaoSolicitada;
  final int aprovada;

  int get total =>
      rascunho + aguardandoAprovacao + correcaoSolicitada + aprovada;

  factory FichasPorStatusModel.fromJson(Map<String, dynamic> json) =>
      FichasPorStatusModel(
        rascunho: json['rascunho'] as int? ?? 0,
        aguardandoAprovacao: json['aguardando_aprovacao'] as int? ?? 0,
        correcaoSolicitada: json['correcao_solicitada'] as int? ?? 0,
        aprovada: json['aprovada'] as int? ?? 0,
      );
}

class DesempenhoAlunoModel {
  const DesempenhoAlunoModel({
    required this.id,
    required this.nome,
    required this.atendimentosTotal,
    required this.atendimentosEmAndamento,
    required this.atendimentosFinalizados,
    required this.fichas,
    this.matricula,
    this.ultimoAtendimentoEm,
  });

  final int id;
  final String nome;
  final String? matricula;
  final int atendimentosTotal;
  final int atendimentosEmAndamento;
  final int atendimentosFinalizados;
  final FichasPorStatusModel fichas;
  final DateTime? ultimoAtendimentoEm;

  bool get semAtividade => atendimentosTotal == 0 && fichas.total == 0;

  factory DesempenhoAlunoModel.fromJson(Map<String, dynamic> json) =>
      DesempenhoAlunoModel(
        id: json['id'] as int,
        nome: json['nome'] as String,
        matricula: json['matricula'] as String?,
        atendimentosTotal: json['atendimentos_total'] as int? ?? 0,
        atendimentosEmAndamento: json['atendimentos_em_andamento'] as int? ?? 0,
        atendimentosFinalizados: json['atendimentos_finalizados'] as int? ?? 0,
        fichas: FichasPorStatusModel.fromJson(
          Map<String, dynamic>.from(json['fichas'] as Map? ?? const {}),
        ),
        ultimoAtendimentoEm: parseApiDate(json['ultimo_atendimento_em']),
      );
}

class DesempenhoProfessorModel {
  const DesempenhoProfessorModel({
    required this.id,
    required this.nome,
    required this.avaliacoesTotal,
    required this.fichasAprovadas,
    required this.correcoesSolicitadas,
    this.ultimaAvaliacaoEm,
  });

  final int id;
  final String nome;
  final int avaliacoesTotal;
  final int fichasAprovadas;
  final int correcoesSolicitadas;
  final DateTime? ultimaAvaliacaoEm;

  factory DesempenhoProfessorModel.fromJson(Map<String, dynamic> json) =>
      DesempenhoProfessorModel(
        id: json['id'] as int,
        nome: json['nome'] as String,
        avaliacoesTotal: json['avaliacoes_total'] as int? ?? 0,
        fichasAprovadas: json['fichas_aprovadas'] as int? ?? 0,
        correcoesSolicitadas: json['correcoes_solicitadas'] as int? ?? 0,
        ultimaAvaliacaoEm: parseApiDate(json['ultima_avaliacao_em']),
      );
}

class DashboardCoordenacaoModel {
  const DashboardCoordenacaoModel({
    required this.alunos,
    required this.professores,
    this.desde,
  });

  final List<DesempenhoAlunoModel> alunos;
  final List<DesempenhoProfessorModel> professores;

  /// Início do período, confirmado pelo servidor. Null = todo o período.
  final DateTime? desde;

  int get atendimentosTotal =>
      alunos.fold(0, (soma, aluno) => soma + aluno.atendimentosTotal);

  int get avaliacoesTotal => professores.fold(
    0,
    (soma, professor) => soma + professor.avaliacoesTotal,
  );

  FichasPorStatusModel get fichas => alunos.fold(
    const FichasPorStatusModel(),
    (soma, aluno) => FichasPorStatusModel(
      rascunho: soma.rascunho + aluno.fichas.rascunho,
      aguardandoAprovacao:
          soma.aguardandoAprovacao + aluno.fichas.aguardandoAprovacao,
      correcaoSolicitada:
          soma.correcaoSolicitada + aluno.fichas.correcaoSolicitada,
      aprovada: soma.aprovada + aluno.fichas.aprovada,
    ),
  );

  /// Mais correções primeiro; depois mais fichas aguardando; depois o nome.
  List<DesempenhoAlunoModel> get alunosOrdenados => [...alunos]
    ..sort((a, b) {
      final correcoes = b.fichas.correcaoSolicitada.compareTo(
        a.fichas.correcaoSolicitada,
      );
      if (correcoes != 0) return correcoes;
      final aguardando = b.fichas.aguardandoAprovacao.compareTo(
        a.fichas.aguardandoAprovacao,
      );
      return aguardando != 0 ? aguardando : _porNome(a.nome, b.nome);
    });

  /// Mais avaliações primeiro; depois o nome.
  List<DesempenhoProfessorModel> get professoresOrdenados =>
      [...professores]..sort((a, b) {
        final avaliacoes = b.avaliacoesTotal.compareTo(a.avaliacoesTotal);
        return avaliacoes != 0 ? avaliacoes : _porNome(a.nome, b.nome);
      });

  static int _porNome(String a, String b) =>
      a.toLowerCase().compareTo(b.toLowerCase());

  factory DashboardCoordenacaoModel.fromJson(Map<String, dynamic> json) =>
      DashboardCoordenacaoModel(
        alunos: [
          for (final item in json['alunos'] as List? ?? const [])
            DesempenhoAlunoModel.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
        ],
        professores: [
          for (final item in json['professores'] as List? ?? const [])
            DesempenhoProfessorModel.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
        ],
        desde: parseApiDate(json['desde']),
      );
}
