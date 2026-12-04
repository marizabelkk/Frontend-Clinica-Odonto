import 'package:flutter_test/flutter_test.dart';
import 'package:ondonto_uninassau/models/dashboard_coordenacao_model.dart';
import 'package:ondonto_uninassau/services/relatorio/relatorio_clinica_pdf.dart';

DashboardCoordenacaoModel _dados({int alunos = 3, Object? estatisticas}) =>
    DashboardCoordenacaoModel.fromJson({
      'alunos': [
        for (var i = 1; i <= alunos; i++)
          {
            'id': i,
            'nome': 'Aluno $i',
            'matricula': i.isEven ? '2026$i' : null,
            'atendimentos_total': i,
            'atendimentos_em_andamento': i % 2,
            'fichas': {'rascunho': 1, 'aprovada': i},
            'ultimo_atendimento_em': i == 1 ? null : '2026-11-0${i % 9 + 1}',
          },
      ],
      'professores': [
        {'id': 9, 'nome': 'Rita Professora', 'avaliacoes_total': 4},
      ],
      'estatisticas': ?estatisticas,
    });

String _cabecalho(List<int> bytes) => String.fromCharCodes(bytes.take(5));

void main() {
  test('gera um PDF com todas as partes', () async {
    final bytes = await gerarRelatorioClinica(
      RelatorioClinica(
        dados: _dados(),
        periodo: 'janeiro a outubro de 2026',
        geradoEm: DateTime(2026, 12, 4, 10, 30),
        geradoPor: 'Fernanda Teste',
        secoes: {...SecaoRelatorio.values},
        avisos: const ['Atendimentos: só contas ativas — veja o guia.'],
        usuariosContados: 7,
      ),
    );
    expect(_cabecalho(bytes), '%PDF-');
  });

  test('lista grande ocupa várias páginas e nomes fora do Latin-1 não '
      'quebram', () async {
    final dados = DashboardCoordenacaoModel.fromJson({
      'alunos': [
        for (var i = 1; i <= 120; i++)
          {'id': i, 'nome': 'Aluno $i 😀 Đặng “Zé”', 'atendimentos_total': 1},
      ],
      'professores': const [],
    });
    final poucas = await gerarRelatorioClinica(
      RelatorioClinica(
        dados: _dados(alunos: 1),
        periodo: 'todo o período',
        geradoEm: DateTime(2026, 12, 4),
        secoes: const {SecaoRelatorio.alunos},
      ),
    );
    final muitas = await gerarRelatorioClinica(
      RelatorioClinica(
        dados: dados,
        periodo: 'todo o período',
        geradoEm: DateTime(2026, 12, 4),
        secoes: const {SecaoRelatorio.alunos, SecaoRelatorio.professores},
      ),
    );
    expect(_cabecalho(muitas), '%PDF-');
    expect(muitas.length, greaterThan(poucas.length));
  });

  test('cada parte sozinha também gera', () async {
    for (final secao in SecaoRelatorio.values) {
      final bytes = await gerarRelatorioClinica(
        RelatorioClinica(
          dados: _dados(alunos: 0),
          periodo: 'dezembro de 2026',
          geradoEm: DateTime(2026, 12, 4),
          secoes: {secao},
        ),
      );
      expect(_cabecalho(bytes), '%PDF-', reason: secao.label);
    }
  });

  test('texto fora da fonte vira equivalente ou "?"', () {
    expect(textoPdf('Ação — “ok” · 1…'), 'Ação - "ok" · 1...');
    expect(textoPdf('Đặng 😀'), '??ng ?');
  });

  test('nome do arquivo sem acento nem barra', () {
    expect(
      nomeArquivoRelatorio('janeiro a março de 2026'),
      'relatorio-clinica-janeiro-a-marco-de-2026.pdf',
    );
    expect(
      nomeArquivoRelatorio('01/10/2026 a 15/11/2026'),
      'relatorio-clinica-01-10-2026-a-15-11-2026.pdf',
    );
    expect(nomeArquivoRelatorio('—'), 'relatorio-clinica.pdf');
  });

  test('as estatísticas do PDF são as mesmas da tela', () {
    final itens = _dados(
      estatisticas: {'pacientes_total': 40},
    ).itensEstatisticas(usuariosContados: 7, pacientesContados: 3);
    final porTitulo = {for (final i in itens) i.titulo: i};
    expect(porTitulo['Aluno com mais fichas aprovadas']!.valor, 'Aluno 3');
    expect(porTitulo['Usuários cadastrados']!.valor, '7');
    // o total da API vale mais que o contado no app
    expect(porTitulo['Pacientes cadastrados']!.valor, '40');
    expect(
      porTitulo['Atendimentos no período']!.detalhe,
      'Somente alunos com conta ativa',
    );
  });
}
