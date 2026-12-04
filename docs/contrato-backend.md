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
