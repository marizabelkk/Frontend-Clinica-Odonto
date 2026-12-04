import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/api_date.dart';
import '../../models/odontograma_model.dart';
import '../../ui/components/components.dart';
import '../../ui/shell/app_headers.dart';
import '../../view_models/odontograma_view_model.dart';
import '../../widgets/botao_alternar_tema.dart';
import 'widgets/grafico_odontograma.dart';
import 'widgets/mapa_dentes.dart';

part 'widgets/odontograma_detalhes_widgets.dart';
part 'widgets/registro_odontograma_dialog.dart';

/// Mapa dos dentes e condições registradas. Com [canEdit], o aluno registra,
/// edita e exclui condições do atendimento atual.
class OdontogramaView extends StatefulWidget {
  const OdontogramaView({
    required this.prontuarioId,
    this.atendimentoId,
    this.canEdit = false,
    this.pacienteNome,
    super.key,
  });

  final int prontuarioId;

  /// Atendimento em andamento (necessário para registrar/editar/excluir).
  final int? atendimentoId;
  final bool canEdit;
  final String? pacienteNome;

  @override
  State<OdontogramaView> createState() => _OdontogramaViewState();
}

class _OdontogramaViewState extends State<OdontogramaView> {
  int? get _atendimentoEditavel => widget.canEdit ? widget.atendimentoId : null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _carregar();
    });
  }

  Future<void> _carregar({bool manterDente = false}) =>
      context.read<OdontogramaViewModel>().load(
        prontuarioId: widget.prontuarioId,
        atendimentoId: widget.atendimentoId,
        manterDente: manterDente,
      );

  Future<void> _salvar({OdontogramaRegistroModel? registro}) async {
    final model = context.read<OdontogramaViewModel>();
    final dente = registro?.numeroDente ?? model.selectedTooth;
    if (dente == null) return;
    final salvou = await showDialog<bool>(
      context: context,
      builder: (_) => _RegistroDialog(
        tooth: dente,
        condicoes: model.condicoes,
        registro: registro,
        onSalvar: (input) => model.save(input, registro: registro),
      ),
    );
    if (salvou != true || !mounted) return;
    showAppSnackBar(
      context,
      registro == null ? 'Condição registrada.' : 'Condição atualizada.',
    );
  }

  Future<void> _excluir(OdontogramaRegistroModel registro) async {
    final model = context.read<OdontogramaViewModel>();
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir condição?'),
        content: Text(
          '${model.condicaoNome(registro.condicaoId)} · face ${registro.face.label.toLowerCase()} do dente ${registro.numeroDente}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          AppDangerButton.filled(
            label: 'Excluir',
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    if (confirmou != true || !mounted) return;
    final erro = await model.remove(registro);
    if (!mounted) return;
    showAppSnackBar(context, erro ?? 'Condição excluída.');
  }

  @override
  Widget build(BuildContext context) {
    final expanded = context.isExpanded;
    return Scaffold(
      appBar: expanded
          ? AppTopBar(
              title: 'Odontograma',
              parentTitle: widget.pacienteNome ?? 'Paciente',
              themeButton: const BotaoAlternarTema(),
            )
          : PageHeader(
              title: 'Odontograma',
              subtitle: widget.pacienteNome,
              actions: [
                if (!context.isCompact)
                  const BotaoAlternarTema(color: Colors.white),
              ],
            ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(
            expanded ? AppSpacing.pageExpanded : AppSpacing.pageCompact,
          ),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSpacing.maxContentWidth,
              ),
              child: Consumer<OdontogramaViewModel>(
                builder: (context, model, _) => _conteudo(model),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _conteudo(OdontogramaViewModel model) {
    final erro = model.errorMessage;
    // Nunca mostra o odontograma de outro paciente enquanto este carrega.
    if (!model.mostra(widget.prontuarioId)) {
      return erro != null && !model.isLoading
          ? AppErrorState(
              title: 'Não foi possível carregar o odontograma',
              message: erro,
              onRetry: _carregar,
            )
          : const AppCard(child: AppListSkeleton());
    }

    final mapa = AppCard(
      title: 'Mapa dos dentes',
      trailing: IconButton(
        tooltip: 'Atualizar',
        onPressed: model.isLoading || model.isSaving
            ? null
            : () => _carregar(manterDente: true),
        icon: const Icon(Icons.refresh),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GraficoOdontograma(
            registrosPorDente: model.registrosPorDente,
            selectedTooth: model.selectedTooth,
            onToothTap: model.selectTooth,
            corDe: (registro) => context.condition.of(
              registro.condicaoId,
              model.condicaoCodigo(registro.condicaoId),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (model.registros.isEmpty)
            Text(
              'Nenhuma condição registrada no odontograma.',
              style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                color: context.brand.textSecondary,
              ),
            )
          else
            _Legenda(model: model),
        ],
      ),
    );
    final painel = _PainelDente(
      model: model,
      atendimentoId: _atendimentoEditavel,
      onAdd: _salvar,
      onEdit: (registro) => _salvar(registro: registro),
      onDelete: _excluir,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        Text(
          _atendimentoEditavel == null
              ? 'Somente consulta. Toque em um dente para ver as condições.'
              : 'Toque em um dente para ver ou registrar condições. Cada condição é salva na hora.',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium!.copyWith(color: context.brand.textSecondary),
        ),
        if (!model.isLoading && (erro != null || model.listaDesatualizada))
          AppNotice.error(
            title: model.listaDesatualizada
                ? 'A alteração foi salva, mas o mapa não atualizou'
                : 'Não foi possível atualizar o odontograma',
            message: erro,
            action: OutlinedButton(
              onPressed: model.isSaving
                  ? null
                  : () => _carregar(manterDente: true),
              child: const Text('Atualizar'),
            ),
          ),
        LayoutBuilder(
          builder: (context, box) => box.maxWidth < 1000
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.lg,
                  children: [mapa, painel],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.lg,
                  children: [
                    Expanded(child: mapa),
                    SizedBox(width: 360, child: painel),
                  ],
                ),
        ),
      ],
    );
  }
}
