# Contrato do app com o back-end

Este documento lista o que o app Flutter já espera da API e ainda não existe, ou existe de forma incompleta. Cada seção diz:

- **Endpoint e formato dos dados** que o app usa.
- **Regras de negócio** que a API precisa garantir. O app esconde botões, mas só a API impede de fato.
- **Banco:** colunas, tabelas e migrações sugeridas.
- **Enquanto não existir:** o que o app faz hoje, para que nada quebre.

O documento é atualizado a cada etapa do front-end. Os endpoints seguem o padrão atual: prefixo `/api/v1`, JSON com nomes em `snake_case`, datas em ISO 8601 (UTC) e erros no formato que a API já usa.

## Convenções gerais

1. **Valores novos de enum.** O app aceita status de ficha e perfis de usuário que ainda não conhece, sem quebrar (veja a seção 1). Mesmo assim, avise antes de criar um valor novo, para que o app ganhe a etiqueta e o fluxo certos.
2. **Campos novos são opcionais para o app.** Quando um campo novo não vem na resposta, o app esconde o recurso. Por isso campos novos podem ser adicionados a qualquer momento, sem versão nova da API.
3. **Endpoints novos.** Se a API responder `405`, ou `404` de rota desconhecida (o `detail` padrão "Recurso não encontrado." ou nenhum `detail`), o app trata o recurso como "ainda não disponível" e não mostra erro. Um `404` com outro `detail` (por exemplo "Ficha não encontrada.") é um erro de verdade e aparece ao usuário. Por isso, ao implementar uma rota nova, o `404` de "registro não existe" precisa vir com uma mensagem própria.
4. **Filtros novos.** Quando a API aplica um filtro, ela devolve o valor aplicado na resposta (como `desde` já faz no dashboard). É assim que o app sabe se o filtro funcionou.
5. **Regras de negócio.** Todo bloqueio descrito aqui deve ser feito na API, com `409 Conflict` (conflito de estado) ou `403 Forbidden` (sem permissão) e uma mensagem em português que possa ser mostrada ao usuário.

## Resumo das pendências

As seções abaixo já estão prontas no app e funcionam com o servidor atual, cada uma com o seu fallback. A exceção é a ação de transferir a correção (4.3), que entra no app quando o endpoint existir. O relatório em PDF (seção 6) não depende do back-end. A tabela resume o que falta do lado do back-end.

| Seção | O que o back-end precisa fazer | Banco | Sem isso, o app… |
|---|---|---|---|
| 1. Valores conhecidos | Nada; só avisar antes de criar valores novos | — | Mostra "não reconhecido" |
| 2.1 Sexo | Validar os três valores em `sexo` | Opcional (padronizar) | Funciona; só não barra texto livre de outros clientes |
| 2.3 Comentário ao aprovar | `observacao` em `ultima_decisao` | — | Mostra o comentário só no histórico |
| 3.1 Limite de rascunho | `409` ao criar o segundo rascunho; trava `FOR UPDATE` | — | Evita sozinho, mas dois aparelhos ainda conseguem |
| 3.2 Troca de especialidade | `409` depois do envio | — | Nada muda (o app não troca especialidade) |
| 4.1 Aluno inativo | `ativo` / `aluno_ativo` nas respostas | — | Não mostra o aviso |
| 4.3 Transferir correção | Endpoint novo e responsável atual | Coluna e tabela novas | A ação ainda não aparece |
| 5.1 e 5.3 Painel | Parâmetro `ate` e bloco `estatisticas` | Coluna em `aprovacoes` | Avisa e calcula com limites |
| 7. Responsável Técnica | Valor no ENUM, grupos de permissão, `GET /alunos` | ENUM | O perfil não tem como ser criado |
| 8. Anular ficha | Endpoint, status `ANULADA` e bloco `anulacao` | ENUM e tabela nova | Avisa que o servidor ainda não permite |
| 9. Odontograma | Histórico, `substituir` e `remover` | Colunas e tabela de eventos | Mapa normal, sem histórico nem mudança de aprovadas |
| 10. Documentos e exames | Upload, download, listagem e remoção, com as regras da ficha | Tabela e armazenamento de arquivos | Avisa que o servidor ainda não guarda documentos; a ficha funciona sem eles |

**Sugestão de ordem:** primeiro o que protege os dados (3.1, 3.2, 8 e 10, este por guardar dados de saúde), depois o perfil da seção 7, que destrava o uso pela Responsável Técnica, e por fim os complementos de tela (2, 4, 5 e 9).

## 1. Status e perfis desconhecidos

**Situação no app.** O status da ficha que o app não reconhece vira "Status não reconhecido": aparece com etiqueta neutra e a ficha fica só para leitura. Um perfil de usuário desconhecido abre a tela "perfil não reconhecido".

**Pedido ao back-end.** Os valores que o app conhece hoje são:

| Campo | Valores |
|---|---|
| `status` da ficha | `RASCUNHO`, `AGUARDANDO_APROVACAO`, `CORRECAO_SOLICITADA`, `APROVADA`, `ANULADA` |
| `perfil` do usuário | `ALUNO`, `PROFESSOR`, `RECEPCAO`, `ADMIN`, `RESPONSAVEL_TECNICA` (seção 7) |
| `tipo` do registro do odontograma | `MARCA`, `REMOCAO` (seção 9) |
| `acao` do histórico do odontograma | `CRIADA`, `EDITADA`, `EXCLUIDA` (seção 9) |
| `tipo` do documento | `EXAME`, `DOCUMENTO`, `TERMO_CONSENTIMENTO` (seção 10) |

O status `ANULADA` está na seção 8. Nos campos das seções 9 e 10, um valor desconhecido também não quebra a tela: a marca é tratada como comum, a ação aparece como "Alteração" e o documento vai para o grupo "Outros".

## 2. Cadastro de paciente e comentário ao aprovar

### 2.1 Sexo/gênero

**Situação no app.** O campo deixou de ser texto livre. Agora é uma lista com três opções, e o app envia exatamente um destes textos em `POST /pacientes` e `PUT /pacientes/{id}`, no campo `sexo`:

| Valor enviado |
|---|
| `Feminino` |
| `Masculino` |
| `Outro` |

Um cadastro antigo com outro texto (por exemplo `F` ou `fem`) continua aparecendo na edição, com o aviso "Valor do cadastro antigo". O valor só muda quando alguém escolhe uma das opções. Na edição, o campo continua opcional.

**Pedido ao back-end.**
- Aceitar em `sexo` apenas os três valores acima (ou vazio), com `422` e a mensagem "Escolha Feminino, Masculino ou Outro." para qualquer outro texto. Atenção: um `PUT` que reenvia um valor antigo sem alteração não deve ser recusado. A sugestão é validar só quando o valor mudar.
- **Banco (opcional):** padronizar só o que é inequívoco, como `feminino` → `Feminino` e `MASCULINO` → `Masculino`. Abreviações como `F` e `M` devem ser revisadas por alguém antes de qualquer troca.

### 2.2 RG

Nenhuma mudança na API. O campo continua opcional, com até 30 caracteres. O app só mostra o exemplo "Número e órgão emissor".

**Exibição.** O prontuário, a ficha e a revisão mostram o RG formatado **quando ele tem só números** em tamanhos usuais: 7 dígitos como `1.234.567`, 8 como `1.234.567-8` e 9 como `12.345.678-9`. Com pontuação, letras ou órgão emissor (`1234567 SSP/PB`), ou com outro tamanho, o app mostra exatamente o que foi gravado. **A API deve continuar guardando o texto como foi digitado:** a formatação é só na tela, para não alterar registros antigos.

### 2.3 Comentário do professor ao aprovar

**Situação no app.** O app agora envia o comentário também na aprovação:

```http
POST /api/v1/fichas/{id}/aprovacoes
{ "decisao": "APROVADA", "observacao": "Boa anamnese." }
```

Se o professor não escrever nada, `observacao` vai como `null`. A API já aceita esse corpo, e o comentário já aparece no histórico da ficha (que vem de `GET /fichas/{id}/aprovacoes`).

**Pedido ao back-end.** Incluir `observacao` em `ultima_decisao` (schema `UltimaDecisaoOut`), nas respostas de ficha e de atendimento:

```json
"ultima_decisao": {
  "professor_nome": "Carla Lima",
  "decisao": "APROVADA",
  "observacao": "Boa anamnese.",
  "criado_em": "2026-12-04T15:00:00"
}
```

- **Quem pode ver:** o aluno responsável pela ficha, os professores, a Responsável Técnica e a Coordenação.
- **Quem não pode ver:** outro aluno que consulta a ficha aprovada de um colega. Para ele, `observacao` deve vir omitido ou `null`, como já acontece com `observacao_correcao` em `_DeOutroAluno`.

**Enquanto não existir.** Sem `ultima_decisao.observacao`, o app não mostra o comentário de aprovação na lista "Meus atendimentos" nem na abertura da ficha. Ele continua visível no histórico.

## 3. Limite de rascunho e troca de especialidade

### 3.1 Um rascunho de cada tipo de ficha por aluno e paciente

**Regra.** Cada aluno pode ter **no máximo uma ficha em `RASCUNHO` de cada `tipo`** (hoje só existe `SEMIOLOGIA`) **para o mesmo prontuário**. Fichas em outros status (`AGUARDANDO_APROVACAO`, `CORRECAO_SOLICITADA`, `APROVADA`) não entram na conta. Rascunhos de outros alunos, de outros pacientes ou de outro tipo de ficha também não.

**Situação no app.** Antes de criar uma ficha, o app chama `GET /atendimentos/meus?status=RASCUNHO` e procura um atendimento com:
- o mesmo `prontuario_id`;
- a mesma especialidade (`especialidade_id` da Semiologia);
- um `ficha_id`;
- `status` igual a `RASCUNHO`.

Se encontrar, o app abre `GET /fichas/{ficha_id}` e oferece "Continuar rascunho". O aluno também pode desistir, e então nada é criado. Se essa consulta falhar, o app **não cria** nada e mostra o erro com "Tentar novamente". Esses campos já existem em `AtendimentoOut`, então essa parte funciona hoje.

O app não substitui a regra na API: dois aparelhos ao mesmo tempo, ou um cliente antigo, ainda conseguem criar um segundo rascunho. Por isso a API precisa garantir a regra.

**Pedido ao back-end.**

1. **`POST /atendimentos/{id}/fichas/semiologia`:** antes de criar, procurar outra ficha `RASCUNHO` do mesmo tipo, do mesmo aluno e do mesmo prontuário. Se existir, responder `409`:

   ```json
   {
     "detail": "Você já tem um rascunho de Semiologia deste paciente. Continue o rascunho em Atendimentos.",
     "codigo": "RASCUNHO_EXISTENTE",
     "atendimento_id": 40,
     "ficha_id": 70
   }
   ```

   O app mostra o `detail`. Os campos `codigo`, `atendimento_id` e `ficha_id` são opcionais, mas permitirão abrir o rascunho direto numa próxima versão do app.

2. **Concorrência (MySQL).** O MySQL não tem índice único parcial. Dentro da transação, travar a linha do prontuário (`SELECT ... FROM prontuarios WHERE id = :id FOR UPDATE`) antes de procurar o rascunho e criar a ficha. Isso impede que duas requisições simultâneas criem dois rascunhos.

3. **`PATCH /fichas/{id}/cancelar-envio`:** quando a ficha voltaria para `RASCUNHO` (nunca foi avaliada) e o aluno já criou outro rascunho do mesmo tipo para o mesmo paciente, responder `409` com o `detail` "Você já tem outro rascunho de Semiologia deste paciente. Envie ou exclua esse rascunho antes de cancelar o envio." O app já mostra o `detail` dos `409` nesse fluxo.

4. **Atendimento vazio.** Hoje o app cria o atendimento (`POST /atendimentos`) e só depois a ficha. Quando a criação da ficha recebe `409`, o app apaga o atendimento que acabou de criar (`DELETE /atendimentos/{id}`), o que a API já permite para atendimentos sem fichas. Sugestão: fazer a mesma verificação também em `POST /atendimentos` quando a especialidade for de um tipo de ficha com limite, para que o atendimento nem chegue a ser criado.

5. **Dados que já existem.** O banco pode já ter alunos com mais de um rascunho para o mesmo paciente. A regra vale só para criações novas: não apagar nada. Para encontrar esses casos:

   ```sql
   SELECT a.aluno_id, a.prontuario_id, f.tipo, COUNT(*) AS rascunhos
   FROM fichas f JOIN atendimentos a ON a.id = f.atendimento_id
   WHERE f.status = 'RASCUNHO'
   GROUP BY a.aluno_id, a.prontuario_id, f.tipo
   HAVING COUNT(*) > 1;
   ```

   Nesses casos, o app oferece continuar o rascunho mais recente (pelo `iniciado_em` do atendimento). Os outros continuam aparecendo em "Atendimentos", onde o aluno pode excluí-los.

6. **Opcional:** aceitar `prontuario_id` como filtro em `GET /atendimentos/meus`, para que o app não precise baixar todos os rascunhos do aluno.

### 3.2 Trava de troca de especialidade

**Situação na API.** `PUT /atendimentos/{id}` (corpo `{"especialidade_id": ...}`) só é recusado quando o atendimento está finalizado (`finalizado_em`). Hoje, um atendimento com ficha enviada, em correção ou **aprovada** pode mudar de especialidade. Com isso, o tipo do atendimento deixa de bater com o que o professor revisou.

**Situação no app.** O app não tem tela para trocar a especialidade de um atendimento e nunca chama esse endpoint. A especialidade de encaminhamento, dentro da ficha, já fica bloqueada depois do envio pelo fluxo da ficha. Nada muda no app.

**Pedido ao back-end.**
- Recusar a troca com `409` quando **qualquer ficha** do atendimento tiver saído de `RASCUNHO` (status diferente de `RASCUNHO` ou `enviada_em` preenchido em algum momento). Mensagem: "A especialidade não pode ser trocada depois que a ficha foi enviada para revisão."
- Isso cobre o caso pedido (atendimento aprovado) e também fichas aguardando revisão ou em correção.
- Recusar também (`409`) a troca para uma especialidade de outro tipo quando o atendimento já tiver uma ficha. Exemplo: um atendimento com ficha de Semiologia não pode virar Cirurgia. Sem isso, o limite de rascunho do item 3.1 deixa de valer.
- Fazer a verificação com as fichas travadas (`lock_by_atendimento`), como em `get_atendimento_for_records`.

## 4. Aluno inativo e transferência da correção

**Contexto.** O aluno pode ficar inativo (por exemplo, com a matrícula cancelada) depois de fazer uma ficha. A API já recusa login e tokens de usuários inativos. Por isso, se uma ficha dele for reaberta ou receber pedido de correção, ninguém consegue corrigi-la: ela fica parada em `CORRECAO_SOLICITADA`.

### 4.1 Situação da conta do aluno nas respostas

**Pedido ao back-end.** Informar se o aluno responsável está ativo:

| Resposta | Campo novo | Exemplo |
|---|---|---|
| `FichaOut.aluno` (`FichaAlunoOut`): `GET /fichas`, `GET /fichas/{id}` | `ativo: bool` | `"aluno": {"id": 2, "nome": "Ana", "matricula": "OD1", "ativo": false}` |
| `AtendimentoOut`: `GET /atendimentos`, `GET /atendimentos/{id}` e os atendimentos do prontuário | `aluno_ativo: bool` | `"aluno_nome": "Ana", "aluno_ativo": false` |

- O valor é o `usuarios.ativo` do aluno **no momento da consulta**. Não é preciso guardar histórico dessa situação.
- **Quem vê:** professores, Coordenação e a Responsável Técnica (seção 7). Para o perfil `ALUNO` (colega consultando ficha aprovada), o campo pode ser omitido.

**Situação no app (já pronto).** Com `ativo: false`:
- O nome aparece como "Ana (inativo)" nas listas de revisão, no Início do professor, na ficha em revisão e nas linhas de atendimento do prontuário.
- A ficha em revisão mostra o aviso "Aluno inativo", que explica o que acontece em cada status:
  - **Aprovada:** se for reaberta, fica parada.
  - **Aguardando:** se pedir correção, fica parada.
  - **Em correção:** a correção está parada.
- A reabertura repete o aviso na tela do motivo e na confirmação.
- No histórico da ficha, os passos feitos pelo aluno (os de `usuario_id` igual ao `aluno.id`) ganham a etiqueta "Aluno inativo". O nome de quem fez e de quem aprovou continua igual.

**Enquanto não existir.** Sem o campo, o app não mostra aviso nem etiqueta. A tela fica como hoje.

### 4.2 Reabrir ou pedir correção com o aluno inativo

**Regra sugerida.** Continuar permitindo. Reabrir é a forma de desfazer uma aprovação errada, e isso não pode depender da situação do aluno. O app já avisa quem reabre. Nenhuma trava nova é necessária nesses endpoints.

### 4.3 Transferir a correção para outro aluno ativo

**Objetivo.** O professor ou a gestão passa a correção de uma ficha parada para outro aluno ativo, sem apagar quem fez, quem aprovou nem quem reabriu.

**Endpoint novo:**

```http
PATCH /api/v1/fichas/{id}/transferir-correcao
{ "aluno_id": 15, "motivo": "Autora com matrícula cancelada." }
```

Resposta `200`: a `FichaOut` atualizada (veja os campos novos abaixo).

**Permissões.** `PROFESSOR`, `ADMIN` e `RESPONSAVEL_TECNICA` (o grupo `REVIEWERS` da seção 7.2, mais a Coordenação).

**Travas (todas na API, com bloqueio da linha da ficha, como em `reopen`):**

| Situação | Resposta |
|---|---|
| Ficha fora de `CORRECAO_SOLICITADA` | `409` "Só é possível transferir uma ficha em correção." |
| Responsável atual ainda ativo | `409` "O aluno responsável está ativo. A transferência é só para alunos inativos." |
| Destino não é `ALUNO`, está inativo ou é o próprio responsável atual | `422`, campo `aluno_id` |
| `motivo` vazio | `422` (mesmas regras do `motivo` da reabertura: 1 a 1000 caracteres) |

**Banco (migração nova):**
- **`fichas.responsavel_correcao_id`** (FK `usuarios.id`, pode ser nulo): o aluno que pode corrigir e reenviar agora. Vazio significa o autor (`atendimentos.aluno_id`).
- **Não alterar `atendimentos.aluno_id`.** O autor original continua registrado para sempre.
- **Tabela nova `ficha_transferencias`**, só para inclusão (nunca editar nem apagar):

  | Coluna | Conteúdo |
  |---|---|
  | `id` | chave |
  | `ficha_id` | a ficha |
  | `de_aluno_id` | quem deixa a correção |
  | `para_aluno_id` | quem recebe |
  | `usuario_id` | quem transferiu |
  | `motivo` | texto |
  | `criado_em` | data e hora |

- **Histórico (`historico_status_ficha`):** uma linha com `status_anterior = status_novo = CORRECAO_SOLICITADA` e `evento = "CORRECAO_TRANSFERIDA"`, com `usuario_id` de quem transferiu. O app já mostra esse passo como "Correção transferida".

**Quem pode editar a ficha depois da transferência.** As verificações de dono (`ensure_owner`, `_ensure_responsible_student`, `get_atendimento_for_records`) passam a aceitar o **responsável atual**: `responsavel_correcao_id`, se preenchido, ou então `atendimentos.aluno_id`. Isso vale para:
- salvar o rascunho;
- reenviar;
- cancelar o envio;
- sinais vitais e odontograma **desse atendimento**.

O autor original perde a edição enquanto a transferência valer.

**Para o aluno que recebe.** `GET /atendimentos/meus` também deve trazer os atendimentos das fichas em que ele é o responsável atual, com dois campos a mais:

```json
"responsavel_correcao": {"id": 15, "nome": "Bruno", "matricula": "OD9", "ativo": true},
"transferida_de": {"id": 2, "nome": "Ana", "matricula": "OD1", "ativo": false}
```

**Na `FichaOut`.** `responsavel_correcao` (mesmo formato do `aluno`, ou `null`) e `transferencias`: lista de `{de, para, por, motivo, criado_em}`, da mais antiga para a mais nova, visível para professor e gestão.

**Reassumir.** Se o autor for reativado enquanto a correção ainda está com outro aluno, o mesmo endpoint devolve a correção a ele, com `aluno_id` igual ao autor. A regra "responsável atual inativo" não vale nesse caso. O evento no histórico é `"CORRECAO_REASSUMIDA"`, e quando o destino é o autor o campo `responsavel_correcao_id` volta a ficar vazio. O app também já tem título para esse evento ("Correção reassumida").

**Depois da aprovação.**
- A ficha mantém `responsavel_correcao_id` e as transferências, para rastrear quem fez cada parte.
- **Decisão pendente com a Coordenação:** nas estatísticas, a ficha aprovada conta para o autor original ou para quem fez a última correção. Sugestão: o atendimento conta para o autor, e a aprovação para quem enviou a versão aprovada.

**No app (próxima etapa, quando o endpoint existir).** Ação "Transferir correção" na ficha em revisão, só quando ela estiver em correção e com o aluno inativo, com escolha de um aluno ativo e o motivo. A lista de alunos vem de `GET /alunos?ativo=true` (seção 7.2, item 5), que precisa estar aberta também ao professor. Enquanto a rota de transferência não existir (convenção 3), a ação não aparece.

## 5. Painel da Coordenação: período personalizado e estatísticas gerais

### 5.1 Data final do período (`ate`)

**Situação no app.** Além dos atalhos (Este mês, Semestre, Tudo), a Coordenação escolhe um período **por meses** (ex.: janeiro a outubro de 2026) ou **por datas** (ex.: 01/10/2026 a 15/11/2026). O app envia:

```http
GET /api/v1/dashboard/coordenacao?desde=2026-01-01T03:00:00.000Z&ate=2026-11-01T03:00:00.000Z
```

- `desde` (já existe): primeiro instante **dentro** do período.
- `ate` (novo): primeiro instante **fora** do período, ou seja, o dia seguinte ao último dia escolhido, à meia-noite no horário local, convertido para UTC.
- O app só manda `ate` quando o período termina **antes de hoje**. Se o período vai até hoje ou depois, a data final não muda nada.

**Pedido ao back-end.**
- Aceitar `ate` em `DashboardQuery`, com a mesma conversão para UTC de `desde`.
- Aplicar `< ate` em todas as contagens, nos mesmos campos de data usados por `desde`:
  - `atendimentos.iniciado_em`;
  - `fichas.criada_em`;
  - `aprovacoes.criado_em`;
  - e, com a regra do item 5.2, `fichas.aprovada_em`.
- **Devolver `ate` na resposta**, como já acontece com `desde` (omitido quando não houver filtro). É assim que o app sabe que a data final foi aplicada.
- Responder `422` quando `ate <= desde`, com a mensagem "A data final deve ser depois da inicial."

**Enquanto não existir.** O app manda `ate`, mas a API ignora o parâmetro e não o devolve. O app mostra o aviso "Data final ainda não aplicada: os números vão de 01/01/2026 até hoje". Os números são os de `desde` até agora, e nada é escondido.

### 5.2 Regras de contagem (decididas)

- **Atendimento:** conta para o **autor original** (`atendimentos.aluno_id`), pela data `iniciado_em`. Uma transferência da correção (seção 4.3) não muda isso.
- **Ficha aprovada:** conta para **quem enviou a versão aprovada**, ou seja, o responsável pela ficha no momento da aprovação. Esse é o `responsavel_correcao_id` da seção 4.3, se estiver preenchido; senão, `atendimentos.aluno_id`. A data usada é `fichas.aprovada_em`, e só contam as fichas **ainda aprovadas**: uma ficha reaberta sai da contagem até ser aprovada de novo.
  - **Banco:** gravar quem era esse aluno no momento da aprovação, para que uma transferência posterior não mude o passado. Sugestão: coluna `aprovacoes.aluno_responsavel_id` (FK `usuarios.id`), preenchida em `decide` quando a decisão é `APROVADA`.
- **Professor que mais aprovou:** número de **atos de aprovação** (`aprovacoes` com decisão `APROVADA`) do professor no período, como `fichas_aprovadas` já faz. Uma reabertura posterior não apaga o ato.

### 5.3 Estatísticas gerais

**Situação no app.** O Painel mostra o card "Estatísticas gerais". Enquanto a API não manda os totais, o app calcula o que consegue:

| Número | Hoje, sem a API | Limitação |
|---|---|---|
| Aluno com mais fichas aprovadas | maior `fichas.aprovada` da lista `alunos` | só contas ativas; a API atual conta pelo autor, não por quem enviou |
| Aluno com mais atendimentos | maior `atendimentos_total` da lista `alunos` | só contas ativas |
| Professor que mais aprovou | maior `fichas_aprovadas` da lista `professores` | só contas ativas |
| Usuários cadastrados | tamanho de `GET /usuarios` | baixa a lista inteira |
| Pacientes cadastrados | tamanho de `GET /pacientes` | baixa a lista inteira |
| Atendimentos no período | soma de `atendimentos_total` dos alunos | só alunos ativos |

Empates aparecem juntos (ex.: "Ana e Bruno"). Um valor zero aparece como "—", com o texto "Nenhum(a) … no período".

**Pedido ao back-end.** Incluir o bloco opcional `estatisticas` na resposta de `GET /dashboard/coordenacao`. Ele leva em conta **todas as contas, inclusive as inativas**, e as regras do item 5.2:

```json
"estatisticas": {
  "usuarios_total": 57,
  "pacientes_total": 310,
  "atendimentos_total": 140,
  "destaques": {
    "aluno_mais_fichas_aprovadas": [
      {"id": 7, "nome": "Eva Souza", "total": 9},
      {"id": 2, "nome": "Bruno Lima", "total": 9}
    ],
    "aluno_mais_atendimentos": [{"id": 2, "nome": "Bruno Lima", "total": 8}],
    "professor_mais_aprovacoes": [{"id": 9, "nome": "Rita Souza", "total": 5}]
  }
}
```

- `usuarios_total` e `pacientes_total` são **gerais**: todos os cadastros existentes, sem filtro de período. Contas inativas contam.
- `atendimentos_total` e os `destaques` seguem o período (`desde` e `ate`).
- Cada destaque é uma lista com **todos os empatados** no maior valor. Se o maior valor for zero, a lista vem vazia ou o campo é omitido.
- **Qualquer campo pode faltar.** O app usa o campo que vier e calcula os outros como na tabela acima.

**Por que pedir isso.** O cálculo do app ignora contas inativas e precisa baixar as listas inteiras de usuários e pacientes a cada atualização. Com o bloco `estatisticas`, essas duas chamadas deixam de ser feitas.

## 6. Relatório em PDF do Painel

**Situação no app.** Pronto. O PDF é montado no próprio app, com os números que o Painel já carregou. **Não há endpoint novo.**

### 6.1 O que vai no PDF

- **Cabeçalho:** "Relatório geral da clínica", o período (o mesmo texto da tela), a data e a hora em que foi gerado e o nome de quem gerou (`usuarios/me`).
- **Partes, escolhidas pela Coordenação antes de gerar:** estatísticas gerais, fichas por status, tabela de alunos e tabela de professores.
- **Observações:** os mesmos limites que a tela avisa. Por exemplo, o servidor ainda não filtrar pela data final, ou o total de atendimentos somar só os alunos com conta ativa.
- **Arquivo:** `relatorio-clinica-<periodo>.pdf`, por exemplo `relatorio-clinica-janeiro-a-outubro-de-2026.pdf`. No navegador, o arquivo é baixado. No celular, abre o compartilhamento do sistema.

### 6.2 O que depende do back-end

Nada além das seções 5.1 e 5.3. Quando `ate` e o bloco `estatisticas` chegarem, o PDF passa a usá-los sozinho, e as observações correspondentes somem.

### 6.3 Limites conhecidos

- O PDF usa a fonte padrão (Helvetica), que cobre o português. Caracteres fora do Latin-1, como emoji ou letras de outros alfabetos num nome, saem como `?`.
- As tabelas listam só as contas ativas, como a tela.
- **Opcional, no futuro:** um relatório gerado no servidor (por exemplo, `GET /dashboard/coordenacao/relatorio.pdf?desde=&ate=`) só valeria a pena se precisar incluir contas inativas ou ser enviado por e-mail. Hoje não é necessário.

## 7. Perfil Responsável Técnica

**Situação no app.** Pronto. O app reconhece `perfil = "RESPONSAVEL_TECNICA"` e também aceita `RESPONSAVEL_TECNICO`. O nome mostrado é "Responsável Técnica".

### 7.1 O que o perfil faz no app

| Área | O que a Responsável Técnica vê e faz |
|---|---|
| Início | O mesmo do professor (fichas aguardando, em correção e aprovadas), mais o cartão "Gestão da clínica" com atalhos |
| Revisões | Igual ao professor: aprova, pede correção e reabre fichas |
| Pacientes | Busca, abre o prontuário, **cadastra, edita e exclui** pacientes |
| Equipe (tela nova) | Lista os **alunos ativos** e as **contas da Recepção**, e cria contas da Recepção |
| Perfil | Igual aos outros perfis |

**Mudança na Recepção:** a opção de excluir paciente saiu do app. A Recepção continua cadastrando e editando.

### 7.2 Pedido ao back-end

**1. Banco.** Incluir o valor no ENUM de `usuarios.perfil`, como já foi feito com `RECEPCAO` em `bootstrap.py`:

```sql
ALTER TABLE usuarios MODIFY COLUMN perfil
  ENUM('ALUNO','PROFESSOR','ADMIN','RECEPCAO','RESPONSAVEL_TECNICA') NOT NULL;
```

E `PerfilUsuario.RESPONSAVEL_TECNICA` em `app/models/enums.py`.

**2. Grupos de permissão** (`app/security/permissions.py`):

```python
RT = (P.RESPONSAVEL_TECNICA,)
REVIEWERS = (P.PROFESSOR, P.RESPONSAVEL_TECNICA)
CLINICAL = (P.ALUNO, P.PROFESSOR, P.ADMIN, P.RESPONSAVEL_TECNICA)
PATIENT_REGISTRY = (P.ALUNO, P.ADMIN, P.RECEPCAO, P.RESPONSAVEL_TECNICA)
PATIENT_DELETE = (P.ADMIN, P.RESPONSAVEL_TECNICA)   # a RECEPCAO sai
```

**3. Rotas do professor.** Nas rotas que hoje usam `permissions.PROFESSOR` (decidir a ficha, listar fichas para revisão, reabrir), trocar por `REVIEWERS`. Nos serviços, toda regra escrita como `user.perfil == PerfilUsuario.PROFESSOR` precisa valer também para a RT. Exemplos em `access.py`: o professor não vê rascunhos (`ficha_visible`, `visible_atendimentos`), e a RT também não deve ver. Vale o mesmo para `fichas.py`, `atendimentos.py` e `odontograma.py`. Sugestão: um helper `is_reviewer(user)`.

**4. Histórico e decisões.** Quando a RT decide ou reabre, `professor_perfil`, `reaberta_perfil` e `usuario_perfil` devem vir como `RESPONSAVEL_TECNICA`. O app mostra "Nome (Responsável Técnica)".

**5. Alunos ativos.** O endpoint `GET /alunos?ativo=true` (proposto na seção 4.3) fica aberto a `REVIEWERS` e `ADMIN`:

```json
[{"id": 2, "nome": "Bruno Lima", "matricula": "20262", "email": "bruno@uninassau.edu.br"}]
```

`email` é opcional. A lista só traz contas ativas de perfil `ALUNO`.

**6. Contas da Recepção.**
- `GET /usuarios?perfil=RECEPCAO`: liberar à RT, **só com esse filtro**. Com outro perfil ou sem filtro, responder `403`.
- `POST /usuarios` com `"perfil": "RECEPCAO"`: liberar à RT. Qualquer outro perfil no corpo responde `403` com mensagem. A conta nasce ativa, com a senha informada (mínimo de 8 caracteres, como hoje).
- Editar, inativar e redefinir a senha continuam só com a Coordenação.

**7. Exclusão de paciente.** A regra atual continua: com atendimentos, `409` e a mensagem atual. Só muda quem pode excluir.

**8. Painel da Coordenação.** A RT aprova fichas. Sugestão: incluí-la na lista `professores` de `GET /dashboard/coordenacao`, com `"perfil": "RESPONSAVEL_TECNICA"` no item. O app já mostra o nome e os números. Se não vier, as aprovações dela simplesmente não aparecem no painel.

**9. Cadastro da RT.** Quem cria a conta é a Coordenação, pelo mesmo formulário de usuários, com senha. O perfil não entra em `PERFIS_CONVIDAVEIS`, como já acontece com Recepção e Coordenação.

### 7.3 Enquanto não existir

| Situação no servidor | O que o app faz |
|---|---|
| Banco ainda sem o valor no ENUM | Não há como criar a conta; nada muda para os outros perfis |
| Rotas de professor ainda sem a RT (`403`) | A mensagem de permissão da API aparece na ação |
| `GET /alunos` responde `404`, `405` ou `403` | Tenta `GET /usuarios?perfil=ALUNO&ativo=true` e confere perfil e situação de cada conta |
| `GET /usuarios` também recusado | O cartão mostra "Ainda não disponível" |
| `GET /usuarios?perfil=RECEPCAO` recusado | O cartão mostra "Ainda não disponível" e esconde "Criar conta" |
| `POST /usuarios` responde `403` | "O servidor ainda não permite que a Responsável Técnica crie contas." |
| `DELETE /pacientes/{id}` responde `403` | A mensagem de permissão aparece, e a lista não muda |

## 8. Anular ficha

**Situação no app.** Pronto. O app reconhece `status = "ANULADA"`: mostra a etiqueta "Anulada", deixa a ficha só para leitura e mostra o motivo e quem anulou. A Coordenação ganhou a ação "Anular ficha" e a lista de fichas anuladas.

### 8.1 Regras de negócio (decididas no app; a API precisa garantir)

1. **Quem anula:** só a Coordenação (`ADMIN`). Qualquer outro perfil recebe `403`.
2. **De que status:** `AGUARDANDO_APROVACAO`, `CORRECAO_SOLICITADA` ou `APROVADA`. Rascunho não se anula (o aluno exclui), e uma ficha já anulada responde `409`.
3. **Motivo obrigatório,** com pelo menos 10 caracteres sem contar os espaços das pontas. Sem isso, `422` com mensagem.
4. **É definitivo.** Não há "desfazer". Para refazer, o aluno começa uma ficha nova, e a anulada não conta no limite de rascunhos da seção 3.
5. **A ficha anulada fica só para leitura** para todos: não aceita edição, envio, decisão, reabertura, cancelamento de envio nem transferência. Também não aceita mudanças no odontograma do atendimento dela (criar, editar, apagar, `substituir` e `remover` da seção 9). Essas rotas respondem `409` com a mensagem "A ficha foi anulada.". Os documentos da seção 10 não são afetados.
6. **Visibilidade:** quem já via a ficha continua vendo, agora anulada. O professor vê as anuladas que não eram rascunho. O aluno vê as próprias. Dos colegas, o aluno só vê as que estavam aprovadas antes de anular, como já acontece com as aprovadas.
7. **Pedido de correção em aberto:** ao anular uma ficha `CORRECAO_SOLICITADA`, `observacao_correcao` deixa de vir no atendimento.
8. **Odontograma:** as marcas da ficha anulada não entram no odontograma consolidado do paciente. Elas continuam visíveis na própria ficha.

### 8.2 Endpoint

`PATCH /api/v1/fichas/{id}/anular`, no mesmo formato de `/reabrir`:

```json
{ "motivo": "Ficha feita no paciente errado." }
```

A resposta é `200` com a ficha atualizada. Os erros são `403`, `404` (ficha não encontrada, **com** `detail`), `409` (status não permite) e `422` (motivo).

### 8.3 Dados nas respostas

Nas respostas de `GET /fichas/{id}`, `GET /fichas?status=ANULADA`, da ficha do aluno e de cada atendimento do prontuário, quando a ficha estiver anulada:

```json
"anulacao": {
  "motivo": "Ficha feita no paciente errado.",
  "anulada_por": "Fernanda Souza",
  "anulada_por_id": 1,
  "anulada_perfil": "ADMIN",
  "anulada_em": "2026-12-03T13:00:00",
  "status_anterior": "APROVADA"
}
```

- `GET /fichas?status=ANULADA` precisa funcionar para o `ADMIN`. A lista "Anuladas" da Coordenação é ordenada por `anulada_em`.
- **Histórico** (`GET /fichas/{id}/historico`): um passo com `status_novo = "ANULADA"`, `status_anterior`, `evento = "FICHA_ANULADA"`, o autor (`usuario_*`) e o motivo em `observacao`. Esse campo é novo no histórico e é opcional. O app também aceita `motivo`.

### 8.4 Banco

- Incluir `ANULADA` no ENUM de `fichas.status` (e de `historico_status`, se for ENUM).
- Tabela `ficha_anulacoes`: `id`, `ficha_id` (único), `motivo` (TEXT), `anulada_por_id` (FK `usuarios`), `status_anterior`, `anulada_em`. Outra opção são colunas na própria `fichas`. A tabela separada mantém o histórico limpo.
- Coluna `observacao` (TEXT, nula) em `historico_status`, para o motivo.

### 8.5 Painel e contagens

As anuladas **não entram** em `fichas` (rascunho, aguardando, correção, aprovada) nem nos destaques e totais do Painel da Coordenação. Uma aprovação que depois foi anulada deixa de contar para o aluno e para o professor. Se quiserem mostrar o número no futuro, o campo `fichas.anulada` é opcional e hoje o app o ignora.

### 8.6 Enquanto não existir

| Situação no servidor | O que o app faz |
|---|---|
| `PATCH /anular` responde `405`, ou `404` de rota desconhecida (`detail` = "Recurso não encontrado." ou sem `detail`) | "O servidor ainda não permite anular fichas.", e a ficha não muda |
| `PATCH /anular` responde `403` | Mostra o `detail` da API, ou "Só a Coordenação pode anular fichas." |
| `GET /fichas?status=ANULADA` responde `400` ou `422` | A lista "Anuladas" mostra "Ainda não disponível" |
| O filtro é ignorado e vêm outras fichas | O app mostra só as que têm `status = ANULADA` |
| Ficha `ANULADA` sem o bloco `anulacao` | O aviso diz "Motivo: não informado" e esconde o autor |

## 9. Odontograma: histórico de versões e mudança de condições aprovadas

**Situação no app.** Pronto, com fallback. Hoje o `PUT` sobrescreve a marca e o `DELETE` a apaga sem deixar rastro. Por isso o professor não sabe o que o aluno editou ou apagou, e uma condição aprovada (por exemplo uma cárie que já foi restaurada) não tem como sair do mapa. O app agora:

- mostra o histórico de cada dente e as versões de cada marca, com quem mudou e quando;
- na revisão, separa as marcas novas, as editadas (antes → depois), as mudanças em condições aprovadas e as marcas apagadas na ficha;
- deixa o aluno, no atendimento aberto, **alterar** ou **pedir a remoção** de uma condição aprovada em outro atendimento, sempre com motivo. A mudança vai para a revisão junto com a ficha.

### 9.1 Regras de negócio (decididas no app; a API precisa garantir)

1. **Nada muda o que já foi aprovado diretamente.** Alterar ou remover uma condição aprovada cria um registro **novo** no atendimento aberto, que aponta para a marca aprovada (`substitui_id`). A marca aprovada continua igual no banco.
2. **Só vale quando a ficha for aprovada.** Até lá, o mapa do paciente continua com a condição aprovada. Quando a ficha do atendimento novo é aprovada, a marca antiga sai do mapa consolidado (alteração: a nova toma o lugar; remoção: o dente fica sem ela). Se a ficha for anulada (seção 8), a mudança não vale.
3. **Quem pode:** o aluno dono do atendimento aberto (rascunho ou correção), como nas outras marcas. A marca de origem precisa ser `APROVADA`, de **outro** atendimento do **mesmo** prontuário, e do tipo `MARCA`. Senão, `409` com mensagem.
4. **Uma mudança pendente por marca.** Se já existe uma mudança ainda não aprovada para a mesma marca (em qualquer atendimento), `409` "Já existe uma mudança pendente para esta condição.".
5. **Motivo obrigatório,** com pelo menos 10 caracteres sem contar os espaços das pontas. Senão, `422`.
6. **Alteração precisa mudar algo** (condição, face ou observação). Senão, `422` "Nada mudou em relação à condição aprovada.". O dente é sempre o da marca aprovada.
7. **Desfazer** é o `DELETE` que já existe, no registro da mudança, enquanto o atendimento puder ser editado. A condição aprovada fica como estava.
8. **Toda criação, edição e exclusão de marca gera um evento** de histórico, inclusive no rascunho. Exclusão não apaga o evento.
9. **Visibilidade do histórico:** a mesma do odontograma do prontuário (`permissions.CLINICAL`), com o mesmo filtro: os eventos de rascunhos que a pessoa não pode ver (por exemplo, rascunho de outro aluno para o professor) não vêm.

### 9.2 Campos novos no registro

Em todo registro de `GET /prontuarios/{id}/odontograma` e nas respostas de criação e edição:

```json
{
  "id": 20,
  "atendimento_id": 50,
  "numero_dente": 11,
  "face": "VESTIBULAR",
  "condicao_id": 7,
  "observacao": null,
  "situacao": "RASCUNHO",
  "tipo": "MARCA",
  "substitui_id": 1,
  "motivo": "Restaurada na clínica em novembro."
}
```

- `tipo`: `MARCA` (padrão) ou `REMOCAO`. Sem o campo, o app trata como `MARCA`.
- `substitui_id`: a marca aprovada que este registro altera (`MARCA`) ou remove (`REMOCAO`). Nulo numa marca comum.
- `motivo`: só com `substitui_id`.
- Num registro `REMOCAO`, `numero_dente`, `face` e `condicao_id` repetem os da marca removida (o app mostra "Remover: Cárie").
- **A lista do prontuário continua trazendo tudo,** inclusive marcas já substituídas. O app tira do mapa a marca que tem uma mudança `APROVADA` apontando para ela, e tira as remoções aprovadas. Assim a versão antiga continua no histórico.

### 9.3 Endpoints novos

**Alterar uma condição aprovada:**
`POST /api/v1/atendimentos/{atendimento_id}/odontograma/registros/{registro_id}/substituir`, em que `atendimento_id` é o atendimento aberto e `registro_id` é a marca aprovada:

```json
{ "numero_dente": 11, "face": "VESTIBULAR", "condicao_id": 7, "observacao": "", "motivo": "Restaurada na clínica em novembro." }
```

**Pedir a remoção:**
`POST /api/v1/atendimentos/{atendimento_id}/odontograma/registros/{registro_id}/remover`

```json
{ "motivo": "Diagnóstico revisto: era mancha, não cárie." }
```

Os dois respondem `201` com o registro novo (formato da 9.2). Os erros são `403`, `404` (atendimento ou marca não encontrados, **com** `detail` próprio, veja a convenção 3), `409` (regras 3 e 4) e `422` (regras 5 e 6).

**Histórico:** `GET /api/v1/prontuarios/{id}/odontograma/historico`, do mais antigo para o mais novo:

```json
{
  "eventos": [
    {
      "registro_id": 5,
      "atendimento_id": 50,
      "acao": "EDITADA",
      "antes":  { "numero_dente": 16, "face": "MESIAL",  "condicao_id": 2, "observacao": null },
      "depois": { "numero_dente": 16, "face": "OCLUSAL", "condicao_id": 2, "observacao": null },
      "usuario_id": 4,
      "usuario_nome": "Joana Silva",
      "criado_em": "2026-12-01T10:05:00"
    }
  ]
}
```

- `acao`: `CRIADA` (sem `antes`), `EDITADA` (com os dois) ou `EXCLUIDA` (sem `depois`). Uma ação que o app não conhece aparece como "Alteração".
- `antes` e `depois` são cópias da marca naquele momento, não referências, porque a marca pode ter sido apagada.
- O app também aceita a lista direto, sem o objeto `eventos`. Itens sem `registro_id`, `atendimento_id` ou estado válido são ignorados.

### 9.4 Banco

- Em `odontograma_registros`: `tipo` ENUM(`MARCA`, `REMOCAO`) NOT NULL DEFAULT `MARCA`; `substitui_id` INT NULL (FK `odontograma_registros.id`, com índice); `motivo` TEXT NULL. Os registros existentes ficam como `MARCA` sem mudança.
- Tabela `odontograma_eventos`: `id`, `odontograma_id` (FK), `registro_id` (sem FK, porque o registro pode ter sido apagado), `atendimento_id` (FK), `acao` ENUM(`CRIADA`, `EDITADA`, `EXCLUIDA`), `antes` JSON NULL, `depois` JSON NULL, `usuario_id` (FK `usuarios`), `criado_em`. O evento é gravado na mesma transação do `POST`, `PUT` ou `DELETE`.
- Os registros que já existem não têm histórico. O app mostra só o que vier.

### 9.5 Enquanto não existir

| Situação no servidor | O que o app faz |
|---|---|
| `GET .../historico` responde `405` ou `404` de rota desconhecida, ou falha | O mapa carrega normalmente. O painel do dente diz "O histórico de versões ainda não está disponível no servidor.", e a revisão avisa que edições e exclusões do aluno não aparecem como mudança |
| `POST .../substituir` ou `.../remover` responde `405` ou `404` de rota desconhecida | "O servidor ainda não permite alterar ou remover condições aprovadas. Se a condição mudou, registre a condição atual como uma marca nova neste atendimento: o professor verá o antes e o agora." Os botões somem até o odontograma ser aberto de novo |
| Registros sem `tipo`, `substitui_id` ou `motivo` | Todos são marcas comuns, como hoje |
| Registro com `substitui_id` de uma marca que não veio na lista | Mostra "Altera uma condição aprovada." sem o antes |

## 10. Documentos e exames do prontuário

**Situação no app.** Pronto, com fallback. Os anexos aparecem em quatro lugares:

- **No Resumo do prontuário**, um cartão "Documentos e exames" logo depois do resumo clínico, com os 3 mais recentes, "Ver todos" (abre a aba) e "Anexar documento".
- **Na aba "Documentos"** do prontuário, a lista completa agrupada em Exames, Documentos e Outros, com "Anexar documento", que permite ligar o anexo a um atendimento.
- **Na ficha de semiologia**, uma seção "Documentos e exames" enquanto a ficha é preenchida. O arquivo é enviado na hora, já ligado àquele atendimento, e também aparece no prontuário. A seção é opcional, e a revisão antes de enviar diz quantos documentos foram anexados. Se o aluno sair sem salvar a ficha, os anexos continuam no prontuário.
- **Na revisão do professor**, uma aba "Documentos" só para consulta, com os anexos do atendimento.

Os arquivos são escolhidos com o seletor nativo do aparelho (pacote `file_picker`), as imagens abrem dentro do app e os PDFs são salvos no aparelho.

> **Termo de consentimento: fica para depois.** O app não gera mais o termo em PDF nem mostra o cartão do termo (o código está no histórico do Git). O tipo `TERMO_CONSENTIMENTO` continua aceito, para guardar um termo assinado em papel e digitalizado. A situação do termo (assinado, pendente, revogado) e a obrigatoriedade voltam quando a clínica definir o fluxo, provavelmente junto com a cirurgia. Veja "Para depois", no fim desta seção.

### 10.1 Regras de negócio (decididas no app; a API precisa garantir)

1. **Quem vê:** os mesmos perfis do prontuário (`permissions.CLINICAL` mais a Responsável Técnica). A Recepção não acessa dados clínicos e não vê os documentos.
2. **Quem anexa pelo prontuário:** aluno, professor, Responsável Técnica e Coordenação.
3. **Quem anexa pela ficha (com `atendimento_id`):** o aluno responsável pelo atendimento (ou quem está com a correção, seção 4.3), e só enquanto a ficha está em `RASCUNHO` ou `CORRECAO_SOLICITADA`. Professor, RT e Coordenação também podem ligar um anexo a qualquer atendimento do prontuário. Para os outros casos, a API responde `409` "A ficha deste atendimento já foi enviada; anexe pelo prontuário." O aluno ainda pode anexar pelo prontuário sem ligar a um atendimento.
   - **No app:** ao anexar pela aba Documentos ou pelo Resumo, o aluno só vê na lista de atendimentos as próprias fichas em `RASCUNHO` ou `CORRECAO_SOLICITADA`, com a explicação "Só aparecem as suas fichas em rascunho ou em correção." Sem nenhuma, o anexo fica só no prontuário. Os outros perfis veem todos os atendimentos que enxergam no prontuário.
   - **Quem está com a ficha:** o app usa `responsavel_correcao_id` (ou `responsavel_correcao.id`) do item de `atendimentos` no `GET /pacientes/{id}/prontuario`, quando vier, e senão `aluno_id`. Hoje a lista do prontuário não traz esse campo. Enquanto não trouxer, quem recebeu a correção (seção 4.3) anexa pela ficha, e o autor ainda vê a ficha transferida na lista, mas a API responde `409`.
4. **Formatos e tamanho:** PDF, JPG e PNG, até 10 MB por arquivo. A API confere o tipo pelo conteúdo, não só pela extensão. Arquivo grande demais: `413`. Formato não aceito: `415` com `detail`.
5. **Remover é exclusão lógica,** com motivo de pelo menos 10 caracteres (`422` sem ele). O arquivo sai da lista, mas fica guardado com quem removeu, quando e por quê.
   - Quem enviou pode remover o próprio documento. Se ele estiver ligado a um atendimento, só enquanto a ficha estiver em `RASCUNHO` ou `CORRECAO_SOLICITADA`. Depois do envio, a API responde `409` "Este documento faz parte de uma ficha já enviada. Peça à Coordenação ou à Responsável Técnica para removê-lo."
   - A Coordenação e a RT removem qualquer documento, em qualquer situação da ficha.
   - Os outros recebem `403`.
6. **Ligação com um atendimento** (`atendimento_id`) é opcional e precisa ser do mesmo prontuário. Senão, `422`.
7. **Ficha anulada (seção 8):** os documentos ligados ao atendimento dela continuam no prontuário.
8. **`assinado_por` é opcional** em qualquer tipo, inclusive no termo.

### 10.2 Endpoints

**Listar:** `GET /api/v1/prontuarios/{id}/documentos`, do mais novo para o mais antigo:

```json
{
  "documentos": [
    {
      "id": 9,
      "tipo": "EXAME",
      "titulo": "Radiografia panorâmica",
      "nome_arquivo": "panoramica.jpg",
      "mime_type": "image/jpeg",
      "tamanho": 184320,
      "data_documento": "2026-12-03",
      "assinado_por": null,
      "atendimento_id": 6,
      "observacao": null,
      "enviado_por": "Joana Silva",
      "enviado_por_id": 4,
      "enviado_em": "2026-12-03T14:00:00"
    }
  ]
}
```

- `tipo`: `EXAME`, `DOCUMENTO` ou `TERMO_CONSENTIMENTO`. Um tipo que o app não conhece aparece no grupo "Outros".
- O app também aceita a lista direto, sem o objeto. Itens sem `id` ou `nome_arquivo` são ignorados. Documentos removidos não vêm.
- **Não há endpoint novo para a ficha.** O app carrega a lista do prontuário e filtra por `atendimento_id`. Se a lista ficar grande, a API pode aceitar o filtro opcional `?atendimento_id=6` e devolver o valor aplicado na resposta (`"atendimento_id": 6`, convenção 4). Hoje o app não depende dele.

**Anexar:** `POST /api/v1/prontuarios/{id}/documentos`, em `multipart/form-data`:

| Campo | Obrigatório | Observação |
|---|---|---|
| `arquivo` | sim | O arquivo, com nome e `Content-Type` |
| `tipo` | sim | `EXAME`, `DOCUMENTO` ou `TERMO_CONSENTIMENTO`. Pela ficha, o app só envia `EXAME` ou `DOCUMENTO` |
| `titulo` | sim | Até 150 caracteres |
| `data_documento` | não | `AAAA-MM-DD`: data do exame ou da assinatura |
| `assinado_por` | não | Quem assinou o documento, se houver |
| `atendimento_id` | não | Atendimento do mesmo prontuário. Pela ficha, vai sempre o atendimento dela (regra 3) |
| `observacao` | não | Texto livre |

A resposta é `201` com o documento no formato da lista. O app recarrega a lista depois do envio e mostra o progresso do upload. Os erros são `403`, `404` (prontuário não encontrado, com `detail` próprio), `409` (regra 3), `413`, `415` e `422`.

**Baixar:** `GET /api/v1/documentos/{id}/arquivo` devolve o conteúdo bruto, com `Content-Type` e `Content-Disposition`. Precisa do mesmo token das outras rotas, porque o app baixa pela API e não por um link público.

**Remover:** `DELETE /api/v1/documentos/{id}` com o corpo `{ "motivo": "..." }`. A resposta é `204`. Os erros são `403` e `409` (regra 5).

### 10.3 Banco e armazenamento

- Tabela `documentos_prontuario`: `id`, `prontuario_id` (FK), `atendimento_id` (FK, nulo), `tipo` ENUM, `titulo` VARCHAR(150), `nome_arquivo`, `mime_type`, `tamanho` INT, `caminho` (onde o arquivo está guardado, nunca exposto na API), `sha256`, `data_documento` DATE NULL, `assinado_por` VARCHAR(150) NULL, `observacao` TEXT NULL, `enviado_por_id` (FK `usuarios`), `enviado_em`, `removido_em` NULL, `removido_por_id` NULL, `motivo_remocao` TEXT NULL.
- Índice em (`prontuario_id`, `atendimento_id`), para a lista do prontuário e o filtro da ficha.
- **Os arquivos ficam fora do banco**, numa pasta do servidor fora da raiz pública (ou num armazenamento de objetos), com o nome gerado pela API (por exemplo o `sha256` ou um UUID), nunca o nome enviado. Configurar `MAX_CONTENT_LENGTH` do Flask em pouco mais de 10 MB.
- São dados de saúde (LGPD): acesso só pela API autenticada, cópia de segurança junto com o banco e nenhum link público.

### 10.4 Enquanto não existir

| Situação no servidor | O que o app faz |
|---|---|
| `GET .../documentos` responde `405` ou `404` de rota desconhecida | O cartão do Resumo diz "O servidor ainda não guarda documentos e exames do prontuário." A aba Documentos mostra "Ainda não disponível" e esconde "Anexar documento" |
| O mesmo, dentro da ficha | A seção "Documentos e exames" diz que o servidor ainda não guarda documentos e que a ficha funciona normalmente sem eles. Não há botão de anexar, e a ficha salva e é enviada como antes |
| O mesmo, na revisão do professor | A aba Documentos mostra o mesmo aviso |
| `GET .../documentos` falha por outro motivo | O cartão, a aba e a seção da ficha mostram o erro com a opção de carregar de novo. O resto do prontuário e da ficha funciona |
| `POST .../documentos` responde `405` ou `404` de rota desconhecida | "O servidor ainda não guarda documentos do prontuário.", e o app passa a tratar o recurso como indisponível |
| `413` ou `415` | "O arquivo passa do limite de 10,0 MB do servidor." ou o `detail` do formato |
| `409` ao anexar pela ficha ou ao remover | O app mostra o `detail` |
| Arquivo que o app não consegue mostrar | A imagem dá lugar a "Salve o arquivo para abrir em outro aplicativo" |

### Para depois (ex.: cirurgia): termo de consentimento

Nada disto precisa existir agora. Fica registrado para quando a clínica definir o fluxo:

- **Situação do termo:** um bloco opcional `termo_consentimento` na lista (`situacao` `ASSINADO`, `PENDENTE` ou `REVOGADO`, `documento_id`, `assinado_em`, `assinado_por`), definido pelo termo mais recente.
- **Revogação:** a situação passa a `REVOGADO` até um termo novo ser anexado, com a tabela `termos_consentimento_eventos` (`prontuario_id`, `situacao`, `documento_id`, `usuario_id`, `motivo`, `criado_em`).
- **Obrigatoriedade:** se a clínica exigir o termo antes de um procedimento, a API responde `409` "O paciente ainda não assinou o termo de consentimento." na ação bloqueada, e o app mostra o `detail`.
- **Modelo para imprimir:** o app chegou a gerar o termo em PDF (commit `c882b96`, `lib/services/relatorio/termo_consentimento_pdf.dart`). A redação precisa ser revisada com a coordenação do curso antes de voltar.
