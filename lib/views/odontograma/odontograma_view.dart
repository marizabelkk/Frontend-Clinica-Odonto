import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/api_date.dart';
import '../../models/odontograma_model.dart';
import '../../ui/components/components.dart';
import '../../ui/shell/app_headers.dart';
import '../../ui/shell/botao_alternar_tema.dart';
import '../../view_models/odontograma_view_model.dart';
import 'widgets/grafico_odontograma.dart';
import 'widgets/mapa_dentes.dart';

part 'widgets/historico_odontograma.dart';
part 'widgets/odontograma_da_ficha.dart';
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
        onSalvar: (input, _) => model.save(input, registro: registro),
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
    // Desfazer o pedido de mudança devolve a condição aprovada como estava.
    final desfaz = registro.mudaAprovada;
    final confirmou = await showAppConfirm(
      context,
      title: desfaz ? 'Desfazer a mudança?' : 'Excluir condição?',
      message: desfaz
          ? 'A condição aprovada continua como estava.'
          : '${model.condicaoNome(registro.condicaoId)} · face ${registro.face.label.toLowerCase()} do dente ${registro.numeroDente}.',
      confirmLabel: desfaz ? 'Desfazer' : 'Excluir',
    );
    if (!confirmou || !mounted) return;
    final erro = await model.remove(registro);
    if (!mounted) return;
    showAppSnackBar(
      context,
      erro ?? (desfaz ? 'Mudança desfeita.' : 'Condição excluída.'),
    );
  }

  Future<void> _alterarAprovada(OdontogramaRegistroModel aprovada) async {
    final model = context.read<OdontogramaViewModel>();
    final salvou = await showDialog<bool>(
      context: context,
      builder: (_) => ChangeNotifierProvider.value(
        value: model,
        child: _RegistroDialog(
          tooth: aprovada.numeroDente,
          condicoes: model.condicoes,
          aprovada: aprovada,
          onSalvar: (input, motivo) =>
              model.alterarAprovada(aprovada, input, motivo: motivo!),
        ),
      ),
    );
    if (salvou == true && mounted) {
      showAppSnackBar(context, 'Alteração enviada com a ficha para revisão.');
    }
  }

  Future<void> _removerAprovada(OdontogramaRegistroModel aprovada) async {
    final model = context.read<OdontogramaViewModel>();
    final pediu = await showDialog<bool>(
      context: context,
      builder: (_) => ChangeNotifierProvider.value(
        value: model,
        child: _MotivoDialog(
          aprovada: aprovada,
          onConfirmar: (motivo) =>
              model.removerAprovada(aprovada, motivo: motivo),
        ),
      ),
    );
    if (pediu == true && mounted) {
      showAppSnackBar(context, 'Remoção enviada com a ficha para revisão.');
    }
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
          child: AppPageBody(
            child: Consumer<OdontogramaViewModel>(
              builder: (context, model, _) => _conteudo(model),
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

    final atendimentoId = _atendimentoEditavel;
    final meusDentes = {
      if (atendimentoId != null)
        for (final r in model.doAtendimento(atendimentoId)) r.numeroDente,
    };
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
            realcados: meusDentes,
            textoRealce: 'com marca sua, que você pode editar',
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
            _Legenda(
              model: model,
              registros: model.registros,
              realce: meusDentes.isEmpty ? null : 'Suas marcas, pode editar',
            ),
        ],
      ),
    );
    final painel = _PainelDente(
      model: model,
      atendimentoId: _atendimentoEditavel,
      onAdd: _salvar,
      onEdit: (registro) => _salvar(registro: registro),
      onDelete: _excluir,
      onAlterarAprovada: _alterarAprovada,
      onRemoverAprovada: _removerAprovada,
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
