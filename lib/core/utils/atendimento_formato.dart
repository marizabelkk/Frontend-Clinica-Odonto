import '../../models/atendimento_model.dart';
import 'api_date.dart';

String tipoAtendimento(MeuAtendimentoModel item) =>
    item.atendimento.especialidadeNome ?? 'Atendimento';

String dataAtendimento(MeuAtendimentoModel item) {
  final data = item.atendimento.iniciadoEm;
  return data == null ? 'Data não informada' : formatarDataHora(data.toLocal());
}
