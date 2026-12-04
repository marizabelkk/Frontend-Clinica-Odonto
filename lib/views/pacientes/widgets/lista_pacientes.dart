import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/paciente_formato.dart';
import '../../../models/paciente_model.dart';
import '../../../ui/components/components.dart';
import '../../../view_models/paciente_view_model.dart';

/// Busca, ordem e lista de pacientes. Cada perfil informa as suas ações.
class ListaPacientes extends StatelessWidget {
  const ListaPacientes({
    required this.model,
    required this.busca,
    required this.foco,
    required this.onBuscar,
    required this.porNome,
    required this.onOrdenar,
    required this.limite,
    required this.onMostrarMais,
    required this.onAbrir,
    required this.onRecarregar,
    this.onCadastrar,
    this.colunaAcoes,
    this.acao,
    this.menu,
    super.key,
  });

  final PacienteViewModel model;
  final TextEditingController busca;
  final FocusNode foco;
  final ValueChanged<String> onBuscar;
  final bool porNome;
  final ValueChanged<bool> onOrdenar;
  final int limite;
  final VoidCallback onMostrarMais, onRecarregar;
  final ValueChanged<PacienteModel> onAbrir;

  /// Null quando o perfil não cadastra pacientes.
  final VoidCallback? onCadastrar;

  /// Última coluna da tabela.
  final AppDataColumn<PacienteModel>? colunaAcoes;

  /// Botão e menu de cada item da lista.
  final Widget Function(PacienteModel paciente)? acao;
  final List<AppMenuAction> Function(PacienteModel paciente)? menu;

  @override
  Widget build(BuildContext context) {
    final pacientes = [...model.pacientes];
    if (porNome) {
      pacientes.sort(
        (a, b) => (a.nomeCompleto ?? '').compareTo(b.nomeCompleto ?? ''),
      );
    }
    final erro = model.errorMessage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppDataTable<PacienteModel>(
          items: pacientes.take(limite).toList(),
          onRowTap: onAbrir,
          search: AppSearchField(
            controller: busca,
            focusNode: foco,
            onChanged: onBuscar,
            suffix: busca.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Limpar busca',
                    onPressed: () {
                      busca.clear();
                      onBuscar('');
                    },
                    icon: const Icon(Icons.close, size: 20),
                  ),
          ),
          filters: [
            AppSortMenu<bool>(
              value: porNome,
              options: const {false: 'Relevância', true: 'Nome A–Z'},
              onChanged: onOrdenar,
            ),
          ],
          primaryAction: context.isExpanded && onCadastrar != null
              ? FilledButton.icon(
                  onPressed: onCadastrar,
                  icon: const Icon(Icons.add, size: 20),
                  label: const Text('Cadastrar paciente'),
                )
              : null,
          columns: [
            AppDataColumn(
              label: 'Nome',
              flex: 4,
              cell: (_, p) => AppNameCell(p.nomeCompleto ?? 'Paciente'),
            ),
            AppDataColumn(
              label: 'CPF',
              flex: 3,
              cell: (_, p) => Text(mascararCpf(p.cpf)),
            ),
            AppDataColumn(
              label: 'Nascimento',
              flex: 3,
              cell: (_, p) => Text(formatarNascimento(p.dataNascimento)),
            ),
            AppDataColumn(
              label: 'Prontuário',
              flex: 3,
              cell: (_, p) => Text(formatarProntuario(p.prontuarioId)),
            ),
            AppDataColumn(
              label: 'Telefone',
              flex: 3,
              cell: (_, p) =>
                  Text((p.celular ?? '').isEmpty ? '—' : p.celular!),
            ),
            ?colunaAcoes,
          ],
          listItemBuilder: (_, p) => AppListItem(
            title: p.nomeCompleto ?? 'Paciente',
            line1: 'CPF ${mascararCpf(p.cpf)}',
            line2:
                'Nasc. ${formatarNascimento(p.dataNascimento)} · Prontuário ${formatarProntuario(p.prontuarioId)}',
            action: acao?.call(p),
            menu: menu?.call(p) ?? const [],
            onTap: () => onAbrir(p),
            asCard: true,
          ),
        ),
        if (model.isLoading && pacientes.isEmpty)
          const AppListSkeleton()
        else if (erro != null)
          AppErrorState(
            title: 'Não foi possível carregar os pacientes',
            message: erro,
            onRetry: onRecarregar,
          )
        else if (pacientes.isEmpty)
          AppEmptyState(
            icon: Icons.manage_search,
            title: 'Nenhum paciente encontrado',
            message: onCadastrar != null
                ? 'Verifique os dados digitados ou cadastre um novo paciente.'
                : 'Verifique os dados digitados.',
          )
        else if (pacientes.length > limite)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: TextButton(
              onPressed: onMostrarMais,
              child: const Text('Mostrar mais'),
            ),
          ),
      ],
    );
  }
}
