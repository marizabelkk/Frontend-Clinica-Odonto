import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/utils/api_date.dart';
import '../../models/dashboard_coordenacao_model.dart';

/// Partes que a Coordenação pode pôr no relatório, na ordem do PDF.
enum SecaoRelatorio {
  estatisticas('Estatísticas gerais'),
  fichas('Fichas por status'),
  alunos('Alunos'),
  professores('Professores');

  const SecaoRelatorio(this.label);

  final String label;
}

/// Tudo o que vai no relatório: os números já carregados no Painel.
class RelatorioClinica {
  const RelatorioClinica({
    required this.dados,
    required this.periodo,
    required this.geradoEm,
    required this.secoes,
    this.geradoPor,
    this.avisos = const [],
    this.usuariosContados,
    this.pacientesContados,
  });

  final DashboardCoordenacaoModel dados;

  /// Ex.: "janeiro a outubro de 2026", igual ao da tela.
  final String periodo;
  final DateTime geradoEm;
  final String? geradoPor;
  final Set<SecaoRelatorio> secoes;

  /// Limites dos números (filtro ainda não aplicado, só contas ativas...).
  final List<String> avisos;
  final int? usuariosContados, pacientesContados;
}

/// Ex.: "relatorio-clinica-janeiro-a-outubro-de-2026.pdf".
String nomeArquivoRelatorio(String periodo) {
  final base = _semAcento(
    periodo.toLowerCase(),
  ).replaceAll(RegExp('[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
  return base.isEmpty ? 'relatorio-clinica.pdf' : 'relatorio-clinica-$base.pdf';
}

/// Abre o compartilhamento do sistema (no navegador, baixa o arquivo).
/// Trocado nos testes, que não têm o plugin.
class CompartilhadorPdf {
  const CompartilhadorPdf();

  Future<void> compartilhar(Uint8List bytes, String nomeArquivo) =>
      Printing.sharePdf(bytes: bytes, filename: nomeArquivo);
}

/// Monta o PDF. Usa só a fonte padrão (Helvetica), que não tem todos os
/// caracteres: os que faltam são trocados por equivalentes (veja [textoPdf]).
Future<Uint8List> gerarRelatorioClinica(RelatorioClinica relatorio) {
  final dados = relatorio.dados;
  final doc = pw.Document(
    title: 'Relatório geral da clínica',
    author: relatorio.geradoPor,
    creator: 'Prontuário Odontológico',
  );
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      footer: (context) => pw.Container(
        alignment: pw.Alignment.centerRight,
        margin: const pw.EdgeInsets.only(top: 12),
        child: pw.Text(
          textoPdf(
            'Prontuário Odontológico · Página ${context.pageNumber} '
            'de ${context.pagesCount}',
          ),
          style: const pw.TextStyle(fontSize: 8, color: _cinza),
        ),
      ),
      build: (_) => [
        ..._cabecalho(relatorio),
        if (relatorio.avisos.isNotEmpty) _avisos(relatorio.avisos),
        for (final secao in SecaoRelatorio.values)
          if (relatorio.secoes.contains(secao)) ...[
            pw.SizedBox(height: 18),
            _titulo(secao.label),
            ...switch (secao) {
              SecaoRelatorio.estatisticas => _estatisticas(relatorio),
              SecaoRelatorio.fichas => _fichas(dados),
              SecaoRelatorio.alunos => _alunos(dados),
              SecaoRelatorio.professores => _professores(dados),
            },
          ],
      ],
    ),
  );
  return doc.save();
}

const _cinza = PdfColor.fromInt(0xFF5F6B7A);
const _borda = PdfColor.fromInt(0xFFD5DBE3);
const _fundo = PdfColor.fromInt(0xFFF1F4F8);
const _aviso = PdfColor.fromInt(0xFFFFF4E0);

List<pw.Widget> _cabecalho(RelatorioClinica relatorio) => [
  pw.Text(
    textoPdf('Relatório geral da clínica'),
    style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
  ),
  pw.SizedBox(height: 6),
  pw.Text(
    textoPdf('Período: ${relatorio.periodo}'),
    style: const pw.TextStyle(fontSize: 12),
  ),
  pw.SizedBox(height: 2),
  pw.Text(
    textoPdf(
      [
        'Gerado em ${formatarDataHora(relatorio.geradoEm)}',
        if (relatorio.geradoPor case final nome?) 'por $nome',
      ].join(' '),
    ),
    style: const pw.TextStyle(fontSize: 9, color: _cinza),
  ),
];

pw.Widget _avisos(List<String> avisos) => pw.Container(
  width: double.infinity,
  margin: const pw.EdgeInsets.only(top: 12),
  padding: const pw.EdgeInsets.all(8),
  decoration: const pw.BoxDecoration(color: _aviso),
  child: pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        'Observações sobre os números',
        style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
      ),
      for (final aviso in avisos)
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 3),
          child: pw.Text(
            textoPdf('- $aviso'),
            style: const pw.TextStyle(fontSize: 9),
          ),
        ),
    ],
  ),
);

pw.Widget _titulo(String texto) => pw.Padding(
  padding: const pw.EdgeInsets.only(bottom: 6),
  child: pw.Text(
    textoPdf(texto),
    style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
  ),
);

pw.Widget _nota(String texto) => pw.Padding(
  padding: const pw.EdgeInsets.only(top: 4),
  child: pw.Text(
    textoPdf(texto),
    style: const pw.TextStyle(fontSize: 8, color: _cinza),
  ),
);

/// Tabela com cabeçalho; as colunas em [numeros] ficam à direita.
pw.Widget _tabela(
  List<String> cabecalho,
  List<List<String>> linhas, {
  Set<int> numeros = const {},
  Map<int, pw.TableColumnWidth>? larguras,
}) => pw.TableHelper.fromTextArray(
  headers: [for (final c in cabecalho) textoPdf(c)],
  data: [
    for (final linha in linhas) [for (final c in linha) textoPdf(c)],
  ],
  border: pw.TableBorder.all(color: _borda, width: 0.5),
  headerDecoration: const pw.BoxDecoration(color: _fundo),
  headerStyle: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
  cellStyle: const pw.TextStyle(fontSize: 8),
  cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
  headerAlignment: pw.Alignment.centerLeft,
  headerAlignments: {for (final i in numeros) i: pw.Alignment.centerRight},
  cellAlignment: pw.Alignment.centerLeft,
  cellAlignments: {for (final i in numeros) i: pw.Alignment.centerRight},
  columnWidths: larguras,
);

List<pw.Widget> _estatisticas(RelatorioClinica relatorio) {
  final dados = relatorio.dados;
  final itens = dados.itensEstatisticas(
    usuariosContados: relatorio.usuariosContados,
    pacientesContados: relatorio.pacientesContados,
  );
  return [
    _tabela(
      ['Indicador', 'Resultado', 'Detalhe'],
      [
        for (final item in itens) [item.titulo, item.valor, item.detalhe],
      ],
      larguras: const {
        0: pw.FlexColumnWidth(3),
        1: pw.FlexColumnWidth(3),
        2: pw.FlexColumnWidth(3),
      },
    ),
    if (dados.destaquesDaLista)
      _nota('Destaques entre as contas ativas. Empates aparecem juntos.'),
  ];
}

List<pw.Widget> _fichas(DashboardCoordenacaoModel dados) {
  final fichas = dados.fichas;
  return [
    _tabela(
      ['Status', 'Fichas'],
      [
        ['Rascunho', '${fichas.rascunho}'],
        ['Aguardando aprovação', '${fichas.aguardandoAprovacao}'],
        ['Correção solicitada', '${fichas.correcaoSolicitada}'],
        ['Aprovadas', '${fichas.aprovada}'],
        ['Total', '${fichas.total}'],
      ],
      numeros: const {1},
      larguras: const {0: pw.FlexColumnWidth(3), 1: pw.FlexColumnWidth(1)},
    ),
    _nota('Somente fichas de alunos com conta ativa.'),
  ];
}

List<pw.Widget> _alunos(DashboardCoordenacaoModel dados) {
  if (dados.alunos.isEmpty) return [_nota('Nenhum aluno ativo no momento.')];
  return [
    _tabela(
      [
        'Aluno',
        'Matrícula',
        'Atend.',
        'Em andamento',
        'Rascunho',
        'Aguardando',
        'Correção',
        'Aprovadas',
        'Último atendimento',
      ],
      [
        for (final aluno in dados.alunosOrdenados)
          [
            aluno.nome,
            aluno.matricula ?? '-',
            '${aluno.atendimentosTotal}',
            '${aluno.atendimentosEmAndamento}',
            '${aluno.fichas.rascunho}',
            '${aluno.fichas.aguardandoAprovacao}',
            '${aluno.fichas.correcaoSolicitada}',
            '${aluno.fichas.aprovada}',
            if (aluno.ultimoAtendimentoEm case final data?)
              formatarDataHora(data)
            else
              '-',
          ],
      ],
      numeros: const {2, 3, 4, 5, 6, 7},
      larguras: const {
        0: pw.FlexColumnWidth(2.6),
        1: pw.FlexColumnWidth(1.6),
        8: pw.FlexColumnWidth(2.8),
      },
    ),
    _nota('Somente contas ativas. Quem tem mais correções aparece primeiro.'),
  ];
}

List<pw.Widget> _professores(DashboardCoordenacaoModel dados) {
  if (dados.professores.isEmpty) {
    return [_nota('Nenhum professor ativo no momento.')];
  }
  return [
    _tabela(
      ['Professor', 'Avaliações', 'Aprovadas', 'Correções', 'Última avaliação'],
      [
        for (final professor in dados.professoresOrdenados)
          [
            professor.nome,
            '${professor.avaliacoesTotal}',
            '${professor.fichasAprovadas}',
            '${professor.correcoesSolicitadas}',
            if (professor.ultimaAvaliacaoEm case final data?)
              formatarDataHora(data)
            else
              '-',
          ],
      ],
      numeros: const {1, 2, 3},
      larguras: const {0: pw.FlexColumnWidth(3), 4: pw.FlexColumnWidth(2)},
    ),
    _nota('Somente contas ativas. Quem avaliou mais fichas aparece primeiro.'),
  ];
}

/// A Helvetica do PDF só tem o Latin-1: travessões viram hífen, aspas curvas
/// viram retas e o que não tiver equivalente vira "?".
String textoPdf(String texto) {
  const trocas = {
    '—': '-',
    '–': '-',
    '‘': "'",
    '’': "'",
    '“': '"',
    '”': '"',
    '…': '...',
    '•': '·',
  };
  final saida = StringBuffer();
  for (final rune in texto.runes) {
    final letra = String.fromCharCode(rune);
    final troca = trocas[letra];
    if (troca != null) {
      saida.write(troca);
    } else if (rune <= 0xFF) {
      saida.write(letra);
    } else {
      saida.write('?');
    }
  }
  return saida.toString();
}

String _semAcento(String texto) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  const para = 'aaaaaeeeeiiiiooooouuuucn';
  return String.fromCharCodes(
    texto.runes.map((r) {
      final i = de.indexOf(String.fromCharCode(r));
      return i < 0 ? r : para.codeUnitAt(i);
    }),
  );
}
