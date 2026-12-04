# Odonto UNINASSAU

Aplicativo **Flutter** (Web e Mobile) da clínica odontológica universitária. O acesso é organizado por perfil e integra o atendimento à API REST do repositório [Backend-Clinica-Odonto](https://github.com/luisaanny74-a11y/Backend-Clinica-Odonto).

## Funcionalidades por perfil

| Perfil | O que faz |
|---|---|
| Aluno | Busca e cadastra pacientes, abre atendimentos, preenche a ficha de Semiologia, usa o odontograma e acompanha correções. |
| Professor | Vê pendências, revisa e aprova ou devolve fichas, consulta aprovadas, devolvidas, atendimentos, prontuários e histórico. |
| Recepção | Busca e cadastra pacientes (sem acesso aos dados clínicos). |
| Coordenação | Dashboard da atuação de alunos e professores; cadastro de usuários com convite por e-mail. |

Também: recuperação de senha por e-mail institucional, ativação de conta pelo link do convite e modo escuro/claro (a escolha é lembrada).

**E-mail institucional:** recuperação, convite e ativação aceitam somente domínios UNINASSAU / Ser Educacional (ex.: `matricula@sempreuninassau.com.br`).

## Tecnologias

Flutter/Dart, Provider (estado), Dio (HTTP) e API REST com autenticação Bearer (JWT).

## Executar

Requisitos: Flutter 3.44+ (Dart 3.12+) no PATH e Chrome. Confira com `flutter doctor`.

```bash
flutter pub get
flutter run -d chrome --web-port 3000 --dart-define=API_BASE_URL=http://localhost:8000
```

- Use a porta **3000**: o link do convite enviado por e-mail aponta para `http://localhost:3000`.
- Inicie a API em outro terminal (veja o README do backend). O app acrescenta `/api/v1/` automaticamente.
- Emulador Android: use `API_BASE_URL=http://10.0.2.2:8000`.

### Conta inicial

Com `SEED_TEST_USERS=true` no backend, existe somente a Coordenação: `coordenadora@uninassau.edu.br` / `admin123`. Ela cadastra os demais perfis na tela **Usuários**: Aluno e Professor recebem um convite por e-mail; Recepção é criada com senha.

### Testar o fluxo de e-mail offline

Com o backend configurado para o Mailpit (veja o README do backend), abra http://localhost:8025, copie o link do convite e abra no navegador para ativar a conta.

## Testes

```bash
flutter test
flutter analyze
```

`test/fixtures/professor_api.json` guarda respostas reais da API usadas nos testes das telas do professor.

## Estrutura (MVVM)

A tela (view) só exibe e dispara ações; o view model guarda o estado; o repositório fala com a API.

```text
lib/
├── core/                    # API (Dio), token, tema e utilitários (e-mail institucional, link de convite, datas)
├── models/                  # DTOs que espelham o JSON da API
├── services/repositories/   # chamadas HTTP, uma classe por área
├── view_models/             # estado das telas (Provider / ChangeNotifier)
├── views/                   # telas por perfil: autenticacao, aluno, professor, recepcao, administracao, pacientes, atendimentos, odontograma
├── ui/                      # components: peças genéricas; shell: menu, cabeçalhos e logo
└── main.dart                # injeção de dependências; abre a ativação de conta se a URL tiver ?convite=
test/                        # testes automatizados
docs/                        # referências do projeto (PDFs) e protótipos das telas
```

## Publicar o front online

```bash
flutter build web --release --dart-define=API_BASE_URL=https://SUA-API
```

Publique a pasta `build/web` em Firebase Hosting, Netlify, Cloudflare Pages ou GitHub Pages. Depois informe a URL pública em `CORS_ORIGINS` e `FRONTEND_BASE_URL` da API.

## Contribuição

1. Crie uma branch para sua alteração.
2. Faça as mudanças e adicione testes quando necessário.
3. Abra um pull request descrevendo o que foi atualizado.
