part of '../prontuario_view.dart';

class _CartaoPaciente extends StatefulWidget {
  const _CartaoPaciente({required this.prontuario, required this.onEditar});

  final ProntuarioModel prontuario;

  /// Null quando o perfil não pode editar o cadastro.
  final VoidCallback? onEditar;

  @override
  State<_CartaoPaciente> createState() => _CartaoPacienteState();
}

class _CartaoPacienteState extends State<_CartaoPaciente> {
  bool _aberto = false;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final paciente = widget.prontuario.paciente;
    final nome = paciente.nomeCompleto ?? 'Paciente';
    final contatos = [
      if ((paciente.celular ?? '').trim().isNotEmpty)
        (Icons.call_outlined, formatarTelefone(paciente.celular!)),
      if ((paciente.rg ?? '').trim().isNotEmpty)
        (Icons.badge_outlined, 'RG ${formatarRg(paciente.rg!)}'),
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppAvatar(nome, size: AppAvatarSize.large),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nome, style: text.titleLarge),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'CPF ${mascararCpf(paciente.cpf)} · ${formatarNascimentoComIdade(paciente.dataNascimento)} · ${paciente.sexo ?? 'Sexo não informado'}',
                      style: text.bodyMedium!.copyWith(
                        color: context.brand.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.onEditar != null)
                IconButton(
                  tooltip: 'Editar paciente',
                  onPressed: widget.onEditar,
                  icon: const Icon(Icons.edit_outlined, size: 20),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final (icone, valor) in contatos)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icone, size: 20, color: context.brand.textSecondary),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(child: Text(valor, style: text.bodyMedium)),
                  ],
                ),
              AppIdChip('Código: ${formatarProntuario(widget.prontuario.id)}'),
              if (paciente.complemento.isNotEmpty)
                TextButton.icon(
                  onPressed: () => setState(() => _aberto = !_aberto),
                  iconAlignment: IconAlignment.end,
                  icon: Icon(
                    _aberto ? Icons.expand_less : Icons.expand_more,
                    size: 20,
                  ),
                  label: Text(_aberto ? 'Ver menos' : 'Ver mais'),
                ),
            ],
          ),
          if (_aberto) ...[
            const Divider(height: AppSpacing.xl),
            Wrap(
              spacing: AppSpacing.xxl,
              runSpacing: AppSpacing.md,
              children: [
                for (final campo in paciente.complemento.entries)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        campo.key,
                        style: text.labelMedium!.copyWith(
                          color: context.brand.textSecondary,
                        ),
                      ),
                      Text(
                        campo.key == 'Telefone fixo'
                            ? formatarTelefone(campo.value)
                            : campo.value,
                        style: text.bodyMedium,
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
