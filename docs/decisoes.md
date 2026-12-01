# Decisões tomadas durante o desenvolvimento

Decisões que o plano não cobria, registradas em uma linha cada.

- Prisma fixado na versão 6 (a 7 exige adapters e outro formato de configuração).
- A validação das requisições é feita com zod dentro das rotas; os schemas são convertidos para JSON Schema só para o Swagger.
- Telefones são guardados só com dígitos (ex.: `11900000004`), para a regra 11 reaproveitar o cliente pelo telefone.
- `POST /auth/register` já devolve `{ token, user }` (igual ao login), para o app entrar direto após o cadastro.
- No cadastro, o `businessName` do profissional começa igual ao nome e o `slug` é gerado a partir dele (com sufixo numérico se repetir).
- Agendamento no passado e fora do expediente retornam 422; conflito retorna 409.
- Na criação/remarcação usa-se `pg_advisory_xact_lock` por profissional para evitar dois agendamentos simultâneos no mesmo horário.
- `DELETE /clients/:id` remove também os atendimentos desse cliente (o modelo não tem cascade nessa relação).
- Ao criar um cliente pelo profissional, se já existir um usuário cliente com o mesmo telefone, o registro já nasce ligado a ele.
- Remarcar só é permitido para atendimentos `AGENDADO`; se o serviço mudar, o preço é copiado do novo serviço.
- Semanas do resumo = faixas de dias do mês (1–7, 8–14, 15–21, 22–28, 29–fim), contando atendimentos não cancelados.
- Taxa de faltas = faltas / (concluídos + faltas).
- `/me/bookings?upcoming=true` = `AGENDADO` com início no futuro; `false` = todo o resto (histórico).
- Os testes de integração usam o banco `agendapro_test` no mesmo Postgres do Docker.
- O seed apaga os dados existentes e recria tudo com datas relativas ao dia em que roda.
- No Flutter 3.50 o Material saiu do SDK para o pacote `material_ui`; o app importa `package:material_ui/material_ui.dart` (e as traduções `GlobalMaterialLocalizations` dele).
- `ProviderScope` sem novas tentativas automáticas (`retry` nulo), para o erro aparecer logo com o botão "Tentar novamente".
- Telas abertas a partir de outra aba (ex.: "Agendar" no detalhe do cliente) são empilhadas com `Navigator.push`, para não trocar a aba da barra inferior.
- Na remarcação, o horário atual do próprio atendimento aparece como ocupado na grade (a API de horários livres não exclui o atendimento sendo remarcado).
- "Último" atendimento na lista de clientes considera só atendimentos já passados e não cancelados.
- No lugar das fotos (fora do escopo) o app usa avatar com as iniciais; o logo do protótipo virou um ícone de calendário.
