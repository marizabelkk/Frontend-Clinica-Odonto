part of '../prontuario_view.dart';

class _CartaoOdontogramas extends StatelessWidget {
  const _CartaoOdontogramas({required this.paciente, required this.pode});

  final PacienteModel paciente;
  final bool pode;

  @override
  Widget build(BuildContext context) {
    final id = paciente.prontuarioId;
    final secundario = Theme.of(
      context,
    ).textTheme.bodyMedium!.copyWith(color: context.brand.textSecondary);
    return AppCard(
      title: 'Odontogramas',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            id == null
                ? 'Odontograma indisponível para este paciente.'
                : 'Consulte o mapa odontológico e os registros vinculados ao prontuário.',
            style: secundario,
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            onPressed: pode && id != null
                ? () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => OdontogramaView(
                        prontuarioId: id,
                        pacienteNome: paciente.nomeCompleto,
                      ),
                    ),
                  )
                : null,
            icon: const Icon(Icons.grid_view_rounded, size: 20),
            label: const Text('Abrir odontograma'),
          ),
        ],
      ),
    );
  }
}
