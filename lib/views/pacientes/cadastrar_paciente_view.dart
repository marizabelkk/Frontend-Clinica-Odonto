import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/paciente_model.dart';
import '../../ui/components/components.dart';
import '../../ui/shell/app_headers.dart';
import '../../ui/shell/app_shell_scope.dart';
import '../../view_models/paciente_view_model.dart';
import '../../widgets/botao_alternar_tema.dart';
import '../autenticacao/widgets/estrutura_autenticacao.dart' show BotaoEnviar;

class CadastrarPacienteView extends StatefulWidget {
  const CadastrarPacienteView({this.paciente, super.key});

  final PacienteModel? paciente;

  @override
  State<CadastrarPacienteView> createState() => _CadastrarPacienteViewState();
}

class _CadastrarPacienteViewState extends State<CadastrarPacienteView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _cpfController = TextEditingController();
  final _rgController = TextEditingController();
  final _sexController = TextEditingController();
  final _cellphoneController = TextEditingController();
  final _birthDateController = TextEditingController();
  final _errorKey = GlobalKey();
  DateTime? _birthDate;
  bool _didSubmit = false;
  String? _error;

  bool get _editing => widget.paciente != null;

  @override
  void initState() {
    super.initState();
    final paciente = widget.paciente;
    if (paciente == null) return;
    _nameController.text = paciente.nomeCompleto ?? '';
    _cpfController.text = paciente.cpf ?? '';
    _rgController.text = paciente.rg ?? '';
    _sexController.text = paciente.sexo ?? '';
    _cellphoneController.text = paciente.celular ?? '';
    final date = DateTime.tryParse(paciente.dataNascimento ?? '');
    if (date != null) _setBirthDate(date);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cpfController.dispose();
    _rgController.dispose();
    _sexController.dispose();
    _cellphoneController.dispose();
    _birthDateController.dispose();
    super.dispose();
  }

  void _setBirthDate(DateTime date) {
    _birthDate = date;
    _birthDateController.text = _dateForDisplay(date);
  }

  Future<void> _chooseBirthDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: 'Data de nascimento',
    );
    if (selected != null && mounted) setState(() => _setBirthDate(selected));
  }

  Future<void> _submit() async {
    setState(() {
      _didSubmit = true;
      _error = null;
    });
    if (!_formKey.currentState!.validate()) return;
    final birthDate = _birthDate;

    final paciente = PacienteModel(
      nomeCompleto: _nameController.text.trim(),
      cpf: _cpfController.text.trim(),
      rg: _rgController.text.trim().isEmpty ? null : _rgController.text.trim(),
      dataNascimento: birthDate == null ? null : _dateForApi(birthDate),
      sexo: _sexController.text.trim(),
      celular: _cellphoneController.text.trim(),
    );
    final model = context.read<PacienteViewModel>();
    final saved = widget.paciente == null
        ? await model.createPatient(paciente)
        : await model.updatePatient(
            PacienteModel(
              pacienteId: widget.paciente!.pacienteId,
              prontuarioId: widget.paciente!.prontuarioId,
              nomeCompleto: paciente.nomeCompleto,
              cpf: paciente.cpf,
              rg: paciente.rg,
              dataNascimento: paciente.dataNascimento,
              sexo: paciente.sexo,
              celular: paciente.celular,
            ),
          );
    if (!mounted) return;
    if (saved != null) {
      Navigator.of(context).pop(saved);
      return;
    }
    setState(() => _error = model.saveErrorMessage);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final errorContext = _errorKey.currentContext;
      if (errorContext != null) Scrollable.ensureVisible(errorContext);
    });
  }

  @override
  Widget build(BuildContext context) {
    final expanded = context.isExpanded;
    final title = _editing ? 'Editar paciente' : 'Cadastrar novo paciente';
    return AppOpenForm(
      child: Scaffold(
        appBar: expanded
            ? AppTopBar(
                title: title,
                parentTitle: 'Pacientes',
                themeButton: const BotaoAlternarTema(),
              )
            : PageHeader(
                title: title,
                actions: [
                  if (!context.isCompact)
                    const BotaoAlternarTema(color: Colors.white),
                ],
              ),
        body: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      child: Form(key: _formKey, child: _sections(expanded)),
                    ),
                  ),
                ),
              ),
              _actions(expanded),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sections(bool expanded) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        _editing
            ? 'Atualize os dados cadastrais do paciente.'
            : 'Preencha os dados para criar o cadastro e o prontuário.',
        style: Theme.of(
          context,
        ).textTheme.bodyMedium!.copyWith(color: context.brand.textSecondary),
      ),
      const SizedBox(height: AppSpacing.lg),
      AppCard(
        title: 'Dados pessoais',
        child: _fields(expanded, [
          AppTextField(
            label: 'Nome completo',
            hint: 'Maria Souza',
            icon: Icons.person_outline,
            required: true,
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            validator: _required('Informe o nome completo.'),
          ),
          AppTextField(
            label: 'CPF',
            hint: 'Somente números',
            icon: Icons.badge_outlined,
            required: !_editing,
            controller: _cpfController,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: _requiredForCreation('Informe o CPF.'),
          ),
          AppTextField(
            label: 'RG',
            icon: Icons.credit_card,
            controller: _rgController,
            textInputAction: TextInputAction.next,
          ),
          AppTextField(
            label: 'Data de nascimento',
            hint: 'Selecione a data',
            icon: Icons.cake_outlined,
            required: !_editing,
            readOnly: true,
            controller: _birthDateController,
            onTap: _chooseBirthDate,
            suffix: IconButton(
              tooltip: 'Abrir calendário',
              onPressed: _chooseBirthDate,
              icon: const Icon(Icons.calendar_month_outlined, size: 20),
            ),
            // O erro some assim que a data é escolhida.
            autovalidateMode: _didSubmit
                ? AutovalidateMode.always
                : AutovalidateMode.disabled,
            validator: _requiredForCreation('Informe a data de nascimento.'),
          ),
          AppTextField(
            label: 'Sexo/gênero',
            hint: 'Conforme informado pelo paciente',
            icon: Icons.wc,
            required: !_editing,
            controller: _sexController,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            validator: _requiredForCreation('Informe sexo/gênero.'),
          ),
        ]),
      ),
      const SizedBox(height: AppSpacing.lg),
      AppCard(
        title: 'Contato',
        child: _fields(expanded, [
          AppTextField(
            label: 'Celular',
            hint: 'DDD e número, somente números',
            icon: Icons.phone_outlined,
            required: !_editing,
            controller: _cellphoneController,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: _requiredForCreation('Informe o celular.'),
          ),
        ]),
      ),
      if (_error != null) ...[
        const SizedBox(height: AppSpacing.lg),
        Semantics(
          key: _errorKey,
          liveRegion: true,
          child: AppNotice.error(title: _error!),
        ),
      ],
    ],
  );

  /// Duas colunas no computador; uma nas telas menores.
  Widget _fields(bool expanded, List<Widget> fields) {
    final columns = expanded ? 2 : 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        for (var i = 0; i < fields.length; i += columns)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.lg,
            children: [
              for (var j = i; j < i + columns; j++)
                Expanded(
                  child: j < fields.length
                      ? fields[j]
                      : const SizedBox.shrink(),
                ),
            ],
          ),
      ],
    );
  }

  Widget _actions(bool expanded) {
    final scheme = Theme.of(context).colorScheme;
    final cancel = OutlinedButton(
      onPressed: () => Navigator.of(context).pop(),
      child: const Text('Cancelar', textAlign: TextAlign.center),
    );
    final save = BotaoEnviar(
      label: _editing ? 'Salvar alterações' : 'Cadastrar paciente',
      loading: context.watch<PacienteViewModel>().isCreating,
      onPressed: _submit,
    );
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: expanded ? AppSpacing.pageExpanded : AppSpacing.pageCompact,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        spacing: AppSpacing.md,
        children: context.isCompact
            ? [Expanded(flex: 2, child: cancel), Expanded(flex: 3, child: save)]
            : [cancel, save],
      ),
    );
  }

  FormFieldValidator<String> _required(String message) =>
      (value) => value == null || value.trim().isEmpty ? message : null;

  FormFieldValidator<String>? _requiredForCreation(String message) =>
      _editing ? null : _required(message);

  String _dateForApi(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  String _dateForDisplay(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year.toString().padLeft(4, '0')}';
}
