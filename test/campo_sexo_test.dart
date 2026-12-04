import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ondonto_uninassau/core/theme/app_theme.dart';
import 'package:ondonto_uninassau/views/pacientes/widgets/campo_sexo.dart';

void main() {
  group('sexo/gênero', () {
    test('reconhece as opções sem diferenciar maiúsculas', () {
      expect(sexoPadronizado(' feminino '), 'Feminino');
      expect(sexoPadronizado('MASCULINO'), 'Masculino');
      expect(sexoPadronizado('outro'), 'Outro');
      expect(sexoPadronizado('F'), isNull);
      expect(sexoPadronizado(null), isNull);
    });

    testWidgets('valor antigo continua visível até escolher uma opção', (
      tester,
    ) async {
      String? escolhido = 'fem';
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => CampoSexo(
                value: escolhido,
                onChanged: (v) => setState(() => escolhido = v),
              ),
            ),
          ),
        ),
      );
      expect(find.text('fem'), findsOneWidget);
      expect(
        find.text('Valor do cadastro antigo. Escolha uma das opções.'),
        findsOneWidget,
      );
      await tester.tap(find.text('fem'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Outro').last);
      await tester.pumpAndSettle();
      expect(escolhido, 'Outro');
    });
  });
}
