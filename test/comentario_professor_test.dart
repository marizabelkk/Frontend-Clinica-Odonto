import 'package:flutter_test/flutter_test.dart';
import 'package:ondonto_uninassau/models/atendimento_model.dart';

void main() {
  group('comentário do professor para o aluno', () {
    Map<String, dynamic> atendimento(String status, String? observacao) => {
      'id': 1,
      'status': status,
      'ultima_decisao': {
        'decisao': status,
        'professor_nome': 'Carla',
        'observacao': observacao,
      },
    };

    test('aparece quando a ficha foi aprovada com comentário', () {
      final item = AtendimentoModel.fromJson(
        atendimento('APROVADA', '  Muito bem.  '),
      );
      expect(item.comentarioProfessor, 'Muito bem.');
    });

    test('some quando a aprovação não tem comentário', () {
      expect(
        AtendimentoModel.fromJson(
          atendimento('APROVADA', '  '),
        ).comentarioProfessor,
        isNull,
      );
    });

    test('na correção, vale o pedido do professor', () {
      final item = AtendimentoModel.fromJson({
        ...atendimento('CORRECAO_SOLICITADA', 'Refaça a anamnese.'),
        'observacao_correcao': 'Refaça a anamnese.',
      });
      expect(item.comentarioProfessor, 'Refaça a anamnese.');
    });
  });
}
