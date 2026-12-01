# API do AgendaPro

Base: `http://localhost:3333` · Documentação interativa (Swagger): `http://localhost:3333/docs`

Todas as rotas, exceto `/auth/*`, exigem o cabeçalho `Authorization: Bearer <token>`.
Rotas de profissional devolvem **403** para clientes e vice-versa. Dados de outro usuário devolvem **404**.

Erros sempre em JSON: `{ "message": "..." }` (400, 401, 403, 404, 409, 422).
Datas em ISO 8601 (UTC). Horário de trabalho e horários livres são calculados no fuso `America/Sao_Paulo`.
Preços são números (`55` = R$ 55,00).

## Comum

| Método | Rota | Descrição |
|---|---|---|
| POST | `/auth/register` | `{ role: "PROFESSIONAL" \| "CLIENT", name, email, phone, password, profession? }` → `201 { token, user }`. Profissional ganha horário padrão (seg–sex 09–18, sáb 09–13) e um `slug`. E-mail repetido → 409 |
| POST | `/auth/login` | `{ email, password }` → `{ token, user }` (com `role`). Credenciais erradas → 401 |
| GET | `/me` | Perfil do usuário logado |
| PUT | `/me` | `{ name?, email?, phone? }`; profissional também `businessName?, profession?, address?, about?, listed?` |

## Profissional

| Método | Rota | Descrição |
|---|---|---|
| GET | `/working-hours` | 7 dias: `[{ weekday (0=dom), startTime, endTime }]` (`null` = fechado) |
| PUT | `/working-hours` | `{ days: [7 itens] }` |
| GET | `/services` | Serviços (ativos e inativos) |
| POST | `/services` | `{ name, durationMinutes, price, active? }` |
| PUT | `/services/:id` | Edição parcial (também reativa com `active: true`) |
| DELETE | `/services/:id` | Desativa (`active = false`) |
| GET | `/clients?search=` | Busca por nome ou telefone. Traz `hasAccount` e `lastAppointmentAt` |
| POST | `/clients` | `{ name, phone, notes? }`. Telefone repetido → 409 |
| GET | `/clients/:id` | Detalhe com `stats { totalAppointments, totalSpent, noShows }` e `history` |
| PUT | `/clients/:id` | Edição parcial |
| DELETE | `/clients/:id` | Remove o cliente e os atendimentos dele → 204 |
| GET | `/appointments?from=&to=` | Agenda do período (`AAAA-MM-DD`, `to` inclusivo; padrão: hoje) |
| GET | `/appointments/available-slots?date=&serviceId=` | `[{ startsAt, time }]` de 15 em 15 min |
| GET | `/appointments/:id` | Detalhe (com cliente, serviço e profissional) |
| POST | `/appointments` | `{ clientId, serviceId, startsAt, notes? }`. Conflito → 409; passado ou fora do expediente → 422 |
| PATCH | `/appointments/:id/status` | `{ status: "CONCLUIDO" \| "CANCELADO" \| "FALTOU" }`. Só a partir de `AGENDADO`, senão 422 |
| PUT | `/appointments/:id` | Remarcar: `{ startsAt, serviceId?, notes? }` |
| GET | `/dashboard/summary?month=AAAA-MM` | `today { count, next }`, `totals { total, scheduled, completed, cancelled, noShows, noShowRate, revenue }`, `weeks [{ label, count }]`, `topServices [{ name, count }]` |

## Cliente

| Método | Rota | Descrição |
|---|---|---|
| GET | `/public/professionals?search=&profession=` | Profissionais com `listed = true` e `minPrice` |
| GET | `/public/professionals/:id` | Negócio, `workingHours` e serviços ativos |
| GET | `/public/professionals/:id/available-slots?date=&serviceId=` | Horários livres |
| POST | `/bookings` | `{ professionalId, serviceId, startsAt }`. Cria/liga o `Client` do profissional (pelo usuário ou pelo telefone), `source = CLIENTE`. Conflito → 409 |
| GET | `/me/bookings?upcoming=true\|false` | Próximos (`AGENDADO` no futuro) ou histórico |
| PATCH | `/bookings/:id/cancel` | Cancela se faltarem mais de 2 h; senão 422 |
