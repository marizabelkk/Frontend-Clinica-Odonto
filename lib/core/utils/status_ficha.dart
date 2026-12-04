import '../../models/ficha_semiologia_model.dart';
import '../theme/app_theme.dart';

extension StatusFichaVisual on StatusFicha {
  /// Nome, ícone e cores do status: `context.status.of(...)`.
  FichaStatus get visual => switch (this) {
    StatusFicha.rascunho => FichaStatus.rascunho,
    StatusFicha.aguardandoAprovacao => FichaStatus.aguardando,
    StatusFicha.correcaoSolicitada => FichaStatus.correcao,
    StatusFicha.aprovada => FichaStatus.aprovada,
    StatusFicha.anulada => FichaStatus.anulada,
    StatusFicha.desconhecido => FichaStatus.desconhecido,
  };
}
