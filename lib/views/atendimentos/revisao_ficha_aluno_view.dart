import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/ficha_semiologia_model.dart';
import '../../models/paciente_model.dart';
import '../../ui/components/components.dart';
import '../../ui/shell/app_headers.dart';
import '../../widgets/botao_alternar_tema.dart';
import 'semiologia/widgets/cartao_paciente_ficha.dart';

class RevisaoFichaSecao {
  const RevisaoFichaSecao({
    required this.title,
    required this.summary,
    required this.completed,
  });

  final String title;
  final String summary;
  final bool completed;
}

/// Resumo da ficha, conferido pelo aluno antes de enviar.
class RevisaoFichaAlunoView extends StatefulWidget {
  const RevisaoFichaAlunoView({
    required this.paciente,
    required this.ficha,
    required this.atendimentoId,
    required this.sections,
    required this.onSubmit,
    super.key,
  });

  final PacienteModel paciente;
  final FichaSemiologiaModel ficha;
  final int atendimentoId;
  final List<RevisaoFichaSecao> sections;

  /// Devolve a mensagem de erro, ou null se enviou.
  final Future<String?> Function() onSubmit;

  @override
  State<RevisaoFichaAlunoView> createState() => _RevisaoFichaAlunoViewState();
}

class _RevisaoFichaAlunoViewState extends State<RevisaoFichaAlunoView> {
  bool _enviando = false;
  String? _erro;

  Future<void> _enviar() async {
    if (_enviando) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    final erro = await widget.onSubmit();
    if (!mounted) return;
    if (erro == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _enviando = false;
      _erro = erro;
    });
  }

  @override
  Widget build(BuildContext context) {
    final expanded = context.isExpanded;
    const padding = EdgeInsets.symmetric(horizontal: AppSpacing.sm);
    // Sair no meio do envio esconderia o resultado.
    return PopScope<bool>(
      canPop: !_enviando,
      child: Scaffold(
        appBar: expanded
            ? const AppTopBar(
                title: 'Revisar e enviar',
                parentTitle: 'Ficha de Semiologia',
                themeButton: BotaoAlternarTema(),
              )
            : PageHeader(
                title: 'Revisar e enviar',
                subtitle: 'Confira o resumo antes de enviar para aprovação.',
                actions: [
                  if (!context.isCompact)
                    const BotaoAlternarTema(color: Colors.white),
                ],
              ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpacing.lg,
                        children: [
                          CartaoPacienteFicha(
                            paciente: widget.paciente,
                            atendimentoId: widget.atendimentoId,
                            ficha: widget.ficha,
                          ),
                          for (final (i, secao) in widget.sections.indexed)
                            _Secao(numero: i + 1, secao: secao),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              AppActionBar(
                notice: _erro == null
                    ? null
                    : AppNotice.error(
                        title: 'Não foi possível enviar a ficha',
                        message: _erro,
                      ),
                children: [
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(padding: padding),
                    onPressed: _enviando
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text(
                      'Voltar e editar',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(padding: padding),
                    onPressed: _enviando ? null : _enviar,
                    child: Text(
                      _enviando ? 'Enviando…' : 'Enviar para aprovação',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Secao extends StatelessWidget {
  const _Secao({required this.numero, required this.secao});

  final int numero;
  final RevisaoFichaSecao secao;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                Text('$numero. ${secao.title}', style: text.titleMedium),
                Text(
                  secao.summary,
                  style: secao.completed
                      ? text.bodyMedium
                      : text.bodyMedium!.copyWith(
                          color: context.brand.textSecondary,
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Icon(
            secao.completed
                ? Icons.check_circle_outline
                : Icons.radio_button_unchecked,
            size: 20,
            color: context.brand.textSecondary,
            semanticLabel: secao.completed ? 'Preenchida' : 'Vazia',
          ),
        ],
      ),
    );
  }
}
