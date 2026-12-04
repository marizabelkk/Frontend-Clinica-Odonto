import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ondonto_uninassau/core/theme/app_theme.dart';
import 'package:ondonto_uninassau/core/utils/status_ficha.dart';
import 'package:ondonto_uninassau/models/atendimento_model.dart';
import 'package:ondonto_uninassau/models/decisao_ficha_model.dart';
import 'package:ondonto_uninassau/models/ficha_semiologia_model.dart';
import 'package:ondonto_uninassau/models/usuario_model.dart';
import 'package:ondonto_uninassau/ui/components/components.dart';

/// Valores que a API ainda vai criar (ex.: ANULADA, RESPONSAVEL_TECNICA) não
/// podem travar as telas de hoje.
void main() {
  group('status de ficha que o app não conhece', () {
    test('vira "desconhecido" em vez de lançar erro', () {
      expect(StatusFicha.fromApi('ANULADA'), StatusFicha.desconhecido);
      expect(StatusFicha.fromApi(''), StatusFicha.desconhecido);
      expect(StatusFicha.fromApi('APROVADA'), StatusFicha.aprovada);
    });

    test('a ficha é lida normalmente', () {
      final ficha = FichaSemiologiaModel.fromJson({
        'id': 1,
        'atendimento_id': 2,
        'status': 'ANULADA',
        'versao': 1,
      });
      expect(ficha.status, StatusFicha.desconhecido);
    });

    test('o atendimento é lido normalmente', () {
      final atendimento = AtendimentoModel.fromJson({
        'id': 3,
        'status': 'ANULADA',
      });
      expect(atendimento.status, StatusFicha.desconhecido);
      expect(AtendimentoModel.fromJson({'id': 4}).status, isNull);
    });

    test('tem nome neutro', () {
      expect(statusFichaLabel('ANULADA'), 'Status não reconhecido');
      expect(statusFichaLabel(null), 'Sem ficha');
      expect(StatusFicha.desconhecido.visual, FichaStatus.desconhecido);
    });

    for (final (nome, tema) in [
      ('claro', AppTheme.lightTheme),
      ('escuro', AppTheme.darkTheme),
    ]) {
      testWidgets('a etiqueta aparece no tema $nome', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: tema,
            home: const Scaffold(
              body: AppStatusChip(FichaStatus.desconhecido),
            ),
          ),
        );
        expect(find.text('Status não reconhecido'), findsOneWidget);
      });
    }
  });

  test('perfil novo da API cai em "desconhecido"', () {
    expect(
      PerfilUsuario.fromApi('RESPONSAVEL_TECNICA'),
      PerfilUsuario.desconhecido,
    );
  });
}
