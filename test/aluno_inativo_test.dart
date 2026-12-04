import 'package:flutter_test/flutter_test.dart';
import 'package:ondonto_uninassau/core/utils/aluno_inativo.dart';
import 'package:ondonto_uninassau/core/utils/historico_ficha.dart';
import 'package:ondonto_uninassau/models/atendimento_model.dart';
import 'package:ondonto_uninassau/models/decisao_ficha_model.dart';
import 'package:ondonto_uninassau/models/ficha_semiologia_model.dart';
import 'package:ondonto_uninassau/models/professor_ficha_model.dart';

void main() {
  group('situação da conta do aluno', () {
    test('lida da ficha e do atendimento', () {
      expect(
        alunoAtivoDe({
          'aluno': {'id': 2, 'ativo': false},
        }),
        isFalse,
      );
      expect(
        alunoAtivoDe({
          'aluno_responsavel': {'ativo': true},
        }),
        isTrue,
      );
      expect(alunoAtivoDe({'aluno_ativo': false}), isFalse);
    });

    test('sem o campo da API, fica desconhecida', () {
      expect(
        alunoAtivoDe({
          'aluno': {'id': 2, 'nome': 'Ana'},
        }),
        isNull,
      );
      expect(alunoAtivoDe({'aluno_ativo': 'sim'}), isNull);
      expect(nomeAlunoComSituacao('Ana', null), 'Ana');
      expect(nomeAlunoComSituacao('Ana', true), 'Ana');
      expect(nomeAlunoComSituacao('Ana', false), 'Ana (inativo)');
    });

    test('os modelos repassam a situação', () {
      final ficha = ProfessorFichaModel.fromJson({
        'id': 1,
        'aluno': {'id': 2, 'nome': 'Ana', 'ativo': false},
      });
      expect(ficha.alunoId, 2);
      expect(ficha.alunoRotulo, 'Ana (inativo)');
      expect(
        FichaSemiologiaModel.fromJson({
          'id': 1,
          'atendimento_id': 3,
          'status': 'APROVADA',
          'versao': 1,
          'aluno': {'id': 2, 'ativo': false},
        }).alunoAtivo,
        isFalse,
      );
      expect(
        AtendimentoModel.fromJson({'id': 3, 'aluno_ativo': false}).alunoAtivo,
        isFalse,
      );
      expect(AtendimentoModel.fromJson({'id': 3}).alunoAtivo, isNull);
    });

    test('o aviso depende do status', () {
      expect(avisoAlunoInativo('APROVADA', 'Ana'), contains('reaberta'));
      expect(
        avisoAlunoInativo('AGUARDANDO_APROVACAO', 'Ana'),
        contains('solicitar correção'),
      );
      expect(
        avisoAlunoInativo('CORRECAO_SOLICITADA', 'Ana'),
        startsWith('A correção está parada'),
      );
      expect(avisoAlunoInativo('RASCUNHO', 'Ana'), isNull);
    });
  });

  test('histórico marca só os passos do aluno inativo, com o nome', () {
    final historico = [
      HistoricoFichaModel(
        statusNovo: 'AGUARDANDO_APROVACAO',
        usuarioId: 2,
        usuarioNome: 'Ana',
        criadoEm: DateTime(2026, 12, 1),
      ),
      HistoricoFichaModel(
        statusNovo: 'APROVADA',
        statusAnterior: 'AGUARDANDO_APROVACAO',
        usuarioId: 7,
        usuarioNome: 'Carla',
        criadoEm: DateTime(2026, 12, 2),
      ),
    ];
    final marcado = montarHistorico(historico, const [], alunoInativoId: 2);
    expect([for (final i in marcado) i.autorInativo], [true, false]);
    expect([for (final i in marcado) i.autor], ['Ana', 'Carla']);
    final semMarca = montarHistorico(historico, const []);
    expect(semMarca.any((i) => i.autorInativo), isFalse);
  });

  test('transferência da correção tem título próprio e não pega decisão', () {
    final itens = montarHistorico(
      [
        HistoricoFichaModel(
          statusNovo: 'CORRECAO_SOLICITADA',
          statusAnterior: 'CORRECAO_SOLICITADA',
          evento: 'CORRECAO_TRANSFERIDA',
          usuarioId: 7,
          usuarioNome: 'Carla',
          criadoEm: DateTime(2026, 12, 3),
        ),
      ],
      [
        DecisaoRegistradaModel(
          decisao: 'CORRECAO_SOLICITADA',
          professorId: 7,
          professorNome: 'Carla',
          observacao: 'Refaça a anamnese.',
          criadoEm: DateTime(2026, 12, 3),
        ),
      ],
    );
    expect(itens.first.titulo, 'Correção transferida');
    expect(itens.first.observacao, isNull);
    expect(itens.last.observacao, 'Refaça a anamnese.');
  });
}
