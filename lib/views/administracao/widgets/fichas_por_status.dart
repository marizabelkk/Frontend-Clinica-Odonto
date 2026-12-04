import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/dashboard_coordenacao_model.dart';

typedef FichasDoStatus = ({
  FichaStatus status,
  int total,
  String nome,
  String nomeCurto,
});

/// Contagens na ordem dos status.
List<FichasDoStatus> fichasPorStatus(FichasPorStatusModel fichas) => [
  (
    status: FichaStatus.rascunho,
    total: fichas.rascunho,
    nome: 'Rascunho',
    nomeCurto: 'Rascunho',
  ),
  (
    status: FichaStatus.aguardando,
    total: fichas.aguardandoAprovacao,
    nome: 'Aguardando aprovação',
    nomeCurto: 'Aguardando',
  ),
  (
    status: FichaStatus.correcao,
    total: fichas.correcaoSolicitada,
    nome: 'Correção solicitada',
    nomeCurto: 'Correção',
  ),
  (
    status: FichaStatus.aprovada,
    total: fichas.aprovada,
    nome: 'Aprovadas',
    nomeCurto: 'Aprovadas',
  ),
];

/// "1 ficha", "2 fichas".
String contagem(int total, String singular, String plural) =>
    '$total ${total == 1 ? singular : plural}';

/// Parte de cada status no total. Os números ficam sempre ao lado, com o nome.
class BarraFichas extends StatelessWidget {
  const BarraFichas(this.fichas, {super.key});

  final FichasPorStatusModel fichas;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: ColoredBox(
        color: Theme.of(context).colorScheme.outlineVariant,
        child: SizedBox(
          height: AppSpacing.sm,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 2,
            children: [
              for (final item in fichasPorStatus(fichas))
                if (item.total > 0)
                  Expanded(
                    flex: item.total,
                    child: ColoredBox(color: context.status.of(item.status).fg),
                  ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Número com o nome embaixo. O nome encolhe só se não couber.
class NumeroComNome extends StatelessWidget {
  const NumeroComNome(this.valor, this.nome, {this.status, super.key});

  final int valor;
  final String nome;
  final FichaStatus? status;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final cor = status == null ? null : context.status.of(status!).fg;
    return MergeSemantics(
      child: Column(
        children: [
          Text('$valor', style: text.titleLarge!.copyWith(color: cor)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              nome,
              style: text.bodySmall!.copyWith(
                color: context.brand.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
