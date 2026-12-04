import '../core/utils/api_date.dart';
import '../core/utils/contagem.dart';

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
    required this.fichas,
    this.matricula,
    this.ultimoAtendimentoEm,
  });

  final int id;
  final String nome;
  final String? matricula;
  final int atendimentosTotal;
  final int atendimentosEmAndamento;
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

/// Quem mais se destacou num número. Empates ficam todos.
class DestaqueModel {
  const DestaqueModel({required this.nomes, required this.total});

  final List<String> nomes;
  final int total;

  /// Ex.: "Ana Souza" ou "Ana Souza e Bruno Lima".
  String get nomesTexto => switch (nomes.length) {
    0 => '',
    1 => nomes.single,
    _ => '${nomes.sublist(0, nomes.length - 1).join(', ')} e ${nomes.last}',
  };

  /// O maior valor maior que zero, com todos os empatados, em ordem de nome.
  static DestaqueModel? maior<T>(
    Iterable<T> itens,
    int Function(T) valor,
    String Function(T) nome,
  ) {
    var maximo = 0;
    for (final item in itens) {
      if (valor(item) > maximo) maximo = valor(item);
    }
    if (maximo == 0) return null;
    final nomes = [
      for (final item in itens)
        if (valor(item) == maximo) nome(item),
    ]..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return DestaqueModel(nomes: nomes, total: maximo);
  }

  /// `[{"nome": "Ana", "total": 9}, ...]` da API; null se não vier.
  static DestaqueModel? tentar(Object? json) {
    if (json is! List || json.isEmpty) return null;
    final nomes = <String>[];
    int? total;
    for (final item in json) {
      if (item is! Map || item['nome'] is! String || item['total'] is! int) {
        return null;
      }
      nomes.add(item['nome'] as String);
      total = item['total'] as int;
    }
    return total == null || total == 0
        ? null
        : DestaqueModel(nomes: nomes, total: total);
  }
}

/// Totais e destaques que só a API sabe calcular por completo (inclui contas
/// inativas e cadastros fora das listas). Cada campo é null quando a API
/// ainda não o manda: o app usa o que consegue calcular.
class EstatisticasClinicaModel {
  const EstatisticasClinicaModel({
    this.usuariosTotal,
    this.pacientesTotal,
    this.atendimentosTotal,
    this.alunoMaisAprovacoes,
    this.alunoMaisAtendimentos,
    this.professorMaisAprovacoes,
  });

  final int? usuariosTotal, pacientesTotal, atendimentosTotal;
  final DestaqueModel? alunoMaisAprovacoes,
      alunoMaisAtendimentos,
      professorMaisAprovacoes;

  /// Sem o bloco ou com valores fora do formato: tudo null.
  factory EstatisticasClinicaModel.fromJson(Object? json) {
    if (json is! Map) return const EstatisticasClinicaModel();
    int? inteiro(String chave) =>
        json[chave] is int ? json[chave] as int : null;
    final destaques = json['destaques'];
    DestaqueModel? destaque(String chave) =>
        destaques is Map ? DestaqueModel.tentar(destaques[chave]) : null;
    return EstatisticasClinicaModel(
      usuariosTotal: inteiro('usuarios_total'),
      pacientesTotal: inteiro('pacientes_total'),
      atendimentosTotal: inteiro('atendimentos_total'),
      alunoMaisAprovacoes: destaque('aluno_mais_fichas_aprovadas'),
      alunoMaisAtendimentos: destaque('aluno_mais_atendimentos'),
      professorMaisAprovacoes: destaque('professor_mais_aprovacoes'),
    );
  }
}

typedef ItemEstatistica = ({String titulo, String valor, String detalhe});

class DashboardCoordenacaoModel {
  const DashboardCoordenacaoModel({
    required this.alunos,
    required this.professores,
    this.desde,
    this.ate,
    this.estatisticas = const EstatisticasClinicaModel(),
  });

  final List<DesempenhoAlunoModel> alunos;
  final List<DesempenhoProfessorModel> professores;

  /// Início do período, confirmado pelo servidor. Null = todo o período.
  final DateTime? desde;

  /// Fim do período (excluído), confirmado pelo servidor. Null = até agora.
  final DateTime? ate;

  final EstatisticasClinicaModel estatisticas;

  /// Atendimentos do período. Sem o total da API, soma os alunos ativos.
  int get atendimentosNoPeriodo =>
      estatisticas.atendimentosTotal ?? atendimentosTotal;

  /// Falso quando o total soma só as contas ativas.
  bool get atendimentosCompletos => estatisticas.atendimentosTotal != null;

  /// Destaques: da API (com contas inativas) ou das contas ativas da lista.
  /// O atendimento conta para o autor; a aprovação, para quem enviou a
  /// versão aprovada (regra da API).
  DestaqueModel? get alunoMaisAprovacoes =>
      estatisticas.alunoMaisAprovacoes ??
      DestaqueModel.maior(alunos, (a) => a.fichas.aprovada, (a) => a.nome);

  DestaqueModel? get alunoMaisAtendimentos =>
      estatisticas.alunoMaisAtendimentos ??
      DestaqueModel.maior(alunos, (a) => a.atendimentosTotal, (a) => a.nome);

  DestaqueModel? get professorMaisAprovacoes =>
      estatisticas.professorMaisAprovacoes ??
      DestaqueModel.maior(professores, (p) => p.fichasAprovadas, (p) => p.nome);

  /// Algum destaque foi calculado no app, só com as contas ativas.
  bool get destaquesDaLista =>
      estatisticas.alunoMaisAprovacoes == null ||
      estatisticas.alunoMaisAtendimentos == null ||
      estatisticas.professorMaisAprovacoes == null;

  /// Os números de "Estatísticas gerais", iguais na tela e no relatório.
  /// [usuariosContados] e [pacientesContados] valem quando a API não manda
  /// os totais; sem nenhum dos dois, o valor fica "—".
  List<ItemEstatistica> itensEstatisticas({
    int? usuariosContados,
    int? pacientesContados,
  }) {
    ItemEstatistica destaque(
      String titulo,
      DestaqueModel? destaque,
      String singular,
      String plural, {
      required String vazio,
    }) => destaque == null
        ? (titulo: titulo, valor: '—', detalhe: vazio)
        : (
            titulo: titulo,
            valor: destaque.nomesTexto,
            detalhe: contagem(destaque.total, singular, plural),
          );
    final usuarios = estatisticas.usuariosTotal ?? usuariosContados;
    final pacientes = estatisticas.pacientesTotal ?? pacientesContados;
    return [
      destaque(
        'Aluno com mais fichas aprovadas',
        alunoMaisAprovacoes,
        'ficha aprovada',
        'fichas aprovadas',
        vazio: 'Nenhuma ficha aprovada no período',
      ),
      destaque(
        'Aluno com mais atendimentos',
        alunoMaisAtendimentos,
        'atendimento',
        'atendimentos',
        vazio: 'Nenhum atendimento no período',
      ),
      destaque(
        'Professor que mais aprovou',
        professorMaisAprovacoes,
        'aprovação',
        'aprovações',
        vazio: 'Nenhuma aprovação no período',
      ),
      (
        titulo: 'Usuários cadastrados',
        valor: usuarios?.toString() ?? '—',
        detalhe: 'Todas as contas, em qualquer data',
      ),
      (
        titulo: 'Pacientes cadastrados',
        valor: pacientes?.toString() ?? '—',
        detalhe: 'Em qualquer data',
      ),
      (
        titulo: 'Atendimentos no período',
        valor: '$atendimentosNoPeriodo',
        detalhe: atendimentosCompletos
            ? 'De todos os alunos'
            : 'Somente alunos com conta ativa',
      ),
    ];
  }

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
        ate: parseApiDate(json['ate']),
        estatisticas: EstatisticasClinicaModel.fromJson(json['estatisticas']),
      );
}
