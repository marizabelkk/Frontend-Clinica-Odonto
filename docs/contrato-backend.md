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
3. **Endpoints novos.** Se a API responder `404` ou `405` em um endpoint novo, o app trata o recurso como "ainda não disponível" e não mostra erro.
4. **Filtros novos.** Quando a API aplica um filtro, ela devolve o valor aplicado na resposta (como `desde` já faz no dashboard). É assim que o app sabe se o filtro funcionou.
5. **Regras de negócio.** Todo bloqueio descrito aqui deve ser feito na API, com `409 Conflict` (conflito de estado) ou `403 Forbidden` (sem permissão) e uma mensagem em português que possa ser mostrada ao usuário.

## 1. Status e perfis desconhecidos

**Situação no app.** O status da ficha que o app não reconhece vira "Status não reconhecido": aparece com etiqueta neutra e a ficha fica só para leitura. Um perfil de usuário desconhecido abre a tela "perfil não reconhecido".

**Pedido ao back-end.** Os valores que o app conhece hoje são:

| Campo | Valores |
|---|---|
| `status` da ficha | `RASCUNHO`, `AGUARDANDO_APROVACAO`, `CORRECAO_SOLICITADA`, `APROVADA` |
| `perfil` do usuário | `ALUNO`, `PROFESSOR`, `RECEPCAO`, `ADMIN` |

Os valores previstos para as próximas etapas são `ANULADA` (status) e `RESPONSAVEL_TECNICA` (perfil). As seções de cada um vão detalhar o contrato.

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

- **Quem pode ver:** o aluno responsável pela ficha, os professores e a Coordenação.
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
