import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/utils/api_date.dart';
import '../../core/utils/paciente_formato.dart';
import '../../models/paciente_model.dart';
import 'relatorio_clinica_pdf.dart' show textoPdf;

/// Texto do modelo de termo. É um ponto de partida: a clínica precisa
/// revisar e aprovar a redação antes de usar.
const paragrafosTermo = [
  'Declaro que fui informado(a), de forma clara e em linguagem acessível, '
      'sobre o exame clínico, o diagnóstico e o plano de tratamento '
      'odontológico propostos, seus benefícios, riscos, alternativas e '
      'cuidados necessários.',
  'Estou ciente de que o atendimento é realizado por alunos de graduação em '
      'Odontologia, sob a supervisão de professores cirurgiões-dentistas, '
      'em ambiente de ensino.',
  'Autorizo a realização dos exames e procedimentos necessários, bem como o '
      'registro de informações, imagens e exames no meu prontuário, que será '
      'guardado com sigilo e usado apenas para o meu atendimento e para fins '
      'de ensino, sem a minha identificação.',
  'Comprometo-me a informar corretamente meu histórico de saúde, os '
      'medicamentos em uso e eventuais alergias, e sei que posso retirar este '
      'consentimento a qualquer momento, sem prejuízo do atendimento já '
      'realizado.',
];

/// `12345678901` vira `123.456.789-01`; outro formato fica como está.
String formatarCpf(String? cpf) {
  final n = (cpf ?? '').replaceAll(RegExp(r'\D'), '');
  if (n.length != 11) return (cpf ?? '').trim();
  return '${n.substring(0, 3)}.${n.substring(3, 6)}.'
      '${n.substring(6, 9)}-${n.substring(9)}';
}

/// Ex.: "termo-consentimento-bruno-lima.pdf".
String nomeArquivoTermo(String? nomePaciente) {
  final base = (nomePaciente ?? '')
      .toLowerCase()
      .replaceAll(RegExp('[áàâã]'), 'a')
      .replaceAll(RegExp('[éê]'), 'e')
      .replaceAll('í', 'i')
      .replaceAll(RegExp('[óôõ]'), 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ç', 'c')
      .replaceAll(RegExp('[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return base.isEmpty
      ? 'termo-consentimento.pdf'
      : 'termo-consentimento-$base.pdf';
}

/// Termo em branco, com os dados do paciente, para imprimir e assinar.
Future<Uint8List> gerarTermoConsentimento(
  PacienteModel paciente, {
  required DateTime geradoEm,
}) {
  final doc = pw.Document(
    title: 'Termo de consentimento',
    creator: 'Prontuário Odontológico',
  );
  pw.Widget texto(String valor, {pw.TextStyle? estilo}) =>
      pw.Text(textoPdf(valor), style: estilo);
  pw.Widget linhaAssinatura(String rotulo) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.SizedBox(height: 28),
      pw.Container(
        height: 0.8,
        color: PdfColors.grey800,
        margin: const pw.EdgeInsets.only(bottom: 4),
      ),
      texto(rotulo, estilo: const pw.TextStyle(fontSize: 9)),
    ],
  );
  final dados = [
    ('Paciente', paciente.nomeCompleto ?? '-'),
    ('Prontuário', formatarProntuario(paciente.prontuarioId)),
    (
      'CPF',
      formatarCpf(paciente.cpf).isEmpty ? '-' : formatarCpf(paciente.cpf),
    ),
    if (rgDoPaciente(paciente.rg) case final rg?) ('RG', rg.substring(3)),
    ('Nascimento', formatarNascimento(paciente.dataNascimento)),
  ];
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(48),
      footer: (context) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: texto(
          'Gerado em ${formatarData(geradoEm)} · '
          'Página ${context.pageNumber} de ${context.pagesCount}',
          estilo: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
        ),
      ),
      build: (context) => [
        texto(
          'Termo de consentimento livre e esclarecido',
          estilo: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
        ),
        texto(
          'Atendimento odontológico na clínica-escola',
          estilo: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 16),
        for (final (rotulo, valor) in dados)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 3),
            child: pw.RichText(
              text: pw.TextSpan(
                children: [
                  pw.TextSpan(
                    text: textoPdf('$rotulo: '),
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.TextSpan(text: textoPdf(valor)),
                ],
              ),
            ),
          ),
        pw.SizedBox(height: 16),
        for (final paragrafo in paragrafosTermo)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 10),
            child: pw.Text(
              textoPdf(paragrafo),
              textAlign: pw.TextAlign.justify,
              style: const pw.TextStyle(lineSpacing: 2),
            ),
          ),
        pw.SizedBox(height: 8),
        texto('Local e data: ______________________, ____/____/________'),
        linhaAssinatura('Assinatura do(a) paciente'),
        linhaAssinatura(
          'Responsável legal, se o paciente for menor ou incapaz '
          '(nome, documento e parentesco)',
        ),
        linhaAssinatura('Aluno(a) responsável pelo atendimento'),
      ],
    ),
  );
  return doc.save();
}
