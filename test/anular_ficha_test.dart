import 'package:flutter_test/flutter_test.dart';
import 'package:ondonto_uninassau/core/theme/app_theme.dart';
import 'package:ondonto_uninassau/core/utils/historico_ficha.dart';
import 'package:ondonto_uninassau/core/utils/status_ficha.dart';
import 'package:ondonto_uninassau/models/decisao_ficha_model.dart';
import 'package:ondonto_uninassau/models/ficha_semiologia_model.dart';
import 'package:ondonto_uninassau/models/professor_ficha_model.dart';

void main() {
  test('ANULADA é um status conhecido, com etiqueta própria', () {
    expect(StatusFicha.fromApi('ANULADA'), StatusFicha.anulada);
    expect(StatusFicha.anulada.visual, FichaStatus.anulada);
    expect(statusFichaLabel('ANULADA'), 'Anulada');
  });

  test('o bloco anulacao traz motivo, autor e status anterior', () {
    final ficha = FichaSemiologiaModel.fromJson({
      'id': 1,
      'atendimento_id': 2,
      'status': 'ANULADA',
      'versao': 3,
      'anulacao': {
        'motivo': '  Paciente errado.  ',
        'anulada_por': 'Fernanda',
        'anulada_por_id': 9,
        'anulada_perfil': 'ADMIN',
        'anulada_em': '2026-12-03T10:00:00',
        'status_anterior': 'APROVADA',
      },
    });
    final a = ficha.anulacao!;
    expect(a.motivo, 'Paciente errado.');
    expect(a.anuladaPor, 'Fernanda (Coordenação)');
    expect(a.anuladaPorId, 9);
    expect(a.anuladaEm, isNotNull);
    expect(a.statusAnterior, 'APROVADA');
  });

  test('sem o bloco, ou com campos fora do formato, nada quebra', () {
    expect(AnulacaoModel.tentar(null), isNull);
    expect(AnulacaoModel.tentar('anulada'), isNull);
    final vazio = AnulacaoModel.tentar({
      'motivo': '   ',
      'anulada_por_id': 'x',
    })!;
    expect(vazio.motivo, isNull);
    expect(vazio.anuladaPorId, isNull);
    expect(
      ProfessorFichaModel.fromJson({'id': 1, 'status': 'ANULADA'}).anulacao,
      isNull,
    );
  });

  test('o histórico mostra a anulação com o motivo', () {
    final itens = montarHistorico([
      HistoricoFichaModel.fromJson({
        'status_novo': 'APROVADA',
        'status_anterior': 'AGUARDANDO_APROVACAO',
        'usuario_nome': 'Carla',
        'criado_em': '2026-12-01T10:00:00',
      }),
      HistoricoFichaModel.fromJson({
        'status_novo': 'ANULADA',
        'status_anterior': 'APROVADA',
        'evento': 'FICHA_ANULADA',
        'usuario_nome': 'Fernanda',
        'usuario_perfil': 'ADMIN',
        'observacao': 'Paciente errado.',
        'criado_em': '2026-12-03T10:00:00',
      }),
    ], const []);
    expect(itens.last.titulo, 'Ficha anulada');
    expect(itens.last.autor, 'Fernanda (Coordenação)');
    expect(itens.last.observacao, 'Paciente errado.');
    // passos antigos, sem observação, continuam iguais
    expect(itens.first.observacao, isNull);
  });
}
