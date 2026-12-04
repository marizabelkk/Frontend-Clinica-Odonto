import '../services/repositories/equipe_repository.dart';
import 'sessao_view_model.dart';

/// Uma lista da tela Equipe: carregando, com erro, indisponível ou pronta.
class ListaEquipe {
  const ListaEquipe({this.itens, this.erro, this.indisponivel = false});

  /// Null enquanto carrega ou quando falhou.
  final List<MembroEquipeModel>? itens;
  final String? erro;

  /// O servidor ainda não oferece a lista a este perfil.
  final bool indisponivel;
}

/// Alunos ativos e contas da Recepção, para a Responsável Técnica.
class EquipeViewModel extends SessaoViewModel {
  EquipeViewModel({required this.repository});

  final EquipeRepository repository;

  ListaEquipe get alunos => _alunos;
  ListaEquipe _alunos = const ListaEquipe();

  ListaEquipe get recepcao => _recepcao;
  ListaEquipe _recepcao = const ListaEquipe();

  bool get criandoConta => _criandoConta;
  bool _criandoConta = false;

  Future<void> load() async {
    _alunos = const ListaEquipe();
    _recepcao = const ListaEquipe();
    notifyListeners();
    final (alunos, recepcao) = await (
      _carregar(repository.listAlunosAtivos),
      _carregar(repository.listRecepcao),
    ).wait;
    _alunos = alunos;
    _recepcao = recepcao;
    notifyListeners();
  }

  /// Null quando deu certo; senão, a mensagem do erro.
  Future<String?> criarRecepcao({
    required String nome,
    required String email,
    required String senha,
  }) async {
    if (_criandoConta) return null;
    _criandoConta = true;
    notifyListeners();
    try {
      final conta = await repository.criarRecepcao(
        nome: nome,
        email: email,
        senha: senha,
      );
      final atuais = _recepcao.itens;
      if (atuais != null) {
        _recepcao = ListaEquipe(
          itens: [...atuais, conta]
            ..sort(
              (a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()),
            ),
        );
      }
      return null;
    } catch (error) {
      return EquipeRepository.mensagemAoCriar(error);
    } finally {
      _criandoConta = false;
      notifyListeners();
    }
  }

  static Future<ListaEquipe> _carregar(
    Future<List<MembroEquipeModel>> Function() buscar,
  ) async {
    try {
      final itens = [...await buscar()]
        ..sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));
      return ListaEquipe(itens: itens);
    } on RecursoIndisponivel {
      return const ListaEquipe(indisponivel: true);
    } catch (error) {
      return ListaEquipe(erro: EquipeRepository.userMessageFor(error));
    }
  }
}
