import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../ui/components/components.dart';
import '../../../pacientes/clinico/cadastro_clinico_ficha.dart';
import '../campos_semiologia.dart';
import 'campos_ficha.dart';

class SecoesSemiologia extends StatelessWidget {
  const SecoesSemiologia({
    required this.titulos,
    required this.keys,
    required this.fechadas,
    required this.onAlternar,
    required this.campos,
    required this.editavel,
    required this.vitaisFalharam,
    required this.vitaisCarregados,
    required this.onRecarregarVitais,
    required this.onEditarVital,
    required this.pacienteId,
    required this.onMudarClinico,
    required this.prontuarioId,
    required this.onAbrirOdontograma,
    required this.documentos,
    required this.onEncaminhar,
    required this.onEspecialidade,
    super.key,
  });

  final List<String> titulos;

  /// Para o menu de seções rolar até cada uma.
  final List<GlobalKey> keys;
  final Set<int> fechadas;
  final ValueChanged<int> onAlternar;
  final CamposSemiologia campos;
  final bool editavel, vitaisFalharam, vitaisCarregados;
  final VoidCallback onRecarregarVitais;
  final ValueChanged<String> onEditarVital;
  final int? pacienteId, prontuarioId;
  final VoidCallback onMudarClinico;
  final ValueChanged<int> onAbrirOdontograma;

  /// Seção "Documentos e exames", montada por quem conhece o atendimento.
  final Widget documentos;
  final ValueChanged<bool> onEncaminhar;
  final ValueChanged<int?> onEspecialidade;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, itens) in _itens(context).indexed)
        Padding(
          key: keys[i],
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: AppSectionCard(
            number: i + 1,
            title: titulos[i],
            open: !fechadas.contains(i),
            onToggle: () => onAlternar(i),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.lg,
              children: itens,
            ),
          ),
        ),
    ],
  );

  List<List<Widget>> _itens(BuildContext context) {
    final prontuarioId = this.prontuarioId;
    return [
      [
        CampoTexto(
          campos.queixa,
          'Queixa principal',
          editavel: editavel,
          hint: 'Descreva de forma resumida o motivo da consulta',
          maxLength: 200,
        ),
        CampoTexto(
          campos.historia,
          'História da doença atual',
          editavel: editavel,
          hint: 'Descreva a história da doença atual e cronologia da queixa',
          linhas: 5,
          maxLength: 1000,
        ),
      ],
      [
        CampoTexto(
          campos.antecedentes,
          'Antecedentes familiares',
          editavel: editavel,
        ),
      ],
      [
        CampoTexto(
          campos.medicamentos,
          'Medicamentos em uso e alergias',
          editavel: editavel,
          hint:
              'Informe medicamentos, alergias, reações conhecidas e observações relevantes.',
          linhas: 6,
          maxLength: 4000,
        ),
        if (pacienteId case final id? when editavel)
          CadastroClinicoFicha(pacienteId: id, aoMudar: onMudarClinico),
      ],
      [
        CampoTexto(
          campos.habitos,
          'Descrição dos hábitos e do histórico',
          editavel: editavel,
          hint:
              'Descreva higiene bucal, frequência de consultas e tratamentos odontológicos anteriores.',
          linhas: 6,
          maxLength: 4000,
        ),
      ],
      [
        if (vitaisFalharam)
          AppErrorState(
            title: 'Não foi possível carregar os sinais vitais',
            message: editavel
                ? 'Pode haver valores já salvos que não aparecem aqui.'
                : null,
            onRetry: onRecarregarVitais,
          ),
        if (editavel)
          Text(
            'Data, horário e aluno responsável são registrados automaticamente.',
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(
              color: context.brand.textSecondary,
            ),
          ),
        if (editavel || vitaisCarregados)
          CamposEmColunas([
            for (final campo in CamposSemiologia.camposVitais)
              CampoVital(
                campos.vitais[campo.key]!,
                campo.label,
                decimal: campo.dec,
                editavel: editavel,
                onEditar: () => onEditarVital(campo.key),
              ),
          ])
        else if (!vitaisFalharam)
          const Text('Carregando…'),
      ],
      [
        Text(
          prontuarioId == null
              ? 'Odontograma indisponível para este paciente.'
              : editavel
              ? 'Marque no odontograma as condições de cada dente (cárie, fratura, restauração...). Você pode editar as suas marcas; as de outros atendimentos são só leitura.'
              : 'Consulte no odontograma as condições de cada dente.',
        ),
        if (prontuarioId != null)
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonalIcon(
              key: const Key('open-odontograma'),
              onPressed: () => onAbrirOdontograma(prontuarioId),
              icon: const Icon(Icons.grid_view_rounded, size: 20),
              label: Text(editavel ? 'Abrir odontograma' : 'Ver odontograma'),
            ),
          ),
      ],
      [documentos],
      [
        CampoTexto(campos.diagnostico, 'Diagnóstico', editavel: editavel),
        CampoTexto(campos.plano, 'Plano de tratamento', editavel: editavel),
        if (editavel)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('Necessita encaminhamento'),
            value: campos.encaminhar,
            onChanged: (valor) => onEncaminhar(valor ?? false),
          )
        else
          CampoLeitura(
            'Necessita encaminhamento',
            campos.encaminhar ? 'Sim' : 'Não',
          ),
        CampoEspecialidade(
          escolhida: campos.especialidadeId,
          editavel: editavel,
          onChanged: onEspecialidade,
        ),
        CampoTexto(
          campos.motivo,
          'Motivo do encaminhamento',
          editavel: editavel,
        ),
        CampoTexto(
          campos.observacoes,
          'Observações gerais',
          editavel: editavel,
        ),
      ],
    ];
  }
}
