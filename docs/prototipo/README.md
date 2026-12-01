# Protótipo de baixa fidelidade – AgendaPro

São 20 telas em três partes: **Acesso**, **Visão do profissional** e **Visão do cliente**.
Abaixo de cada tela estão o objetivo e os endpoints da API do projeto (`/api`) que ela consome.
**18 das 20 telas consomem a API própria do projeto** (a C4 usa a resposta do agendamento feito na C3), o que atende ao requisito de no mínimo 3 telas integradas a APIs do projeto.

Visão geral de todas as telas:

![Visão geral](00-visao-geral.png)

Lista completa de endpoints: [`docs/api.md`](../api.md).

---

## Acesso

### A1 – Login
![A1 – Login](A1-login.png)

**Objetivo:** entrar com e-mail e senha. Depois do login o app abre a visão certa pelo perfil do usuário (profissional ou cliente).
**API:** `POST /auth/login`

### A2 – Criar conta
![A2 – Criar conta](A2-criar-conta.png)

**Objetivo:** cadastro escolhendo "Profissional" ou "Cliente". O campo Profissão só aparece para profissional.
**API:** `POST /auth/register`

---

## Visão do profissional

Barra inferior: Agenda · Clientes · Resumo · Ajustes.

### P1 – Agenda do dia
![P1 – Agenda](P1-agenda.png)

**Objetivo:** ver os atendimentos do dia escolhido na faixa da semana, com horário, cliente, serviço, valor e status. Botão "Novo" para agendar.
**API:** `GET /appointments?from=&to=`

### P2 – Novo atendimento
![P2 – Novo atendimento](P2-novo-atendimento.png)

**Objetivo:** agendar escolhendo cliente → serviço → data → horário livre.
**API:** `GET /clients`, `GET /services`, `GET /appointments/available-slots`, `POST /appointments`

### P3 – Detalhe do atendimento
![P3 – Detalhe do atendimento](P3-detalhe-atendimento.png)

**Objetivo:** concluir, marcar falta, cancelar, remarcar ou chamar o cliente no WhatsApp.
**API:** `GET /appointments/:id`, `PATCH /appointments/:id/status`, `PUT /appointments/:id`

### P4 – Clientes
![P4 – Clientes](P4-clientes.png)

**Objetivo:** lista de clientes com busca por nome ou telefone.
**API:** `GET /clients?search=`

### P5 – Detalhe do cliente
![P5 – Detalhe do cliente](P5-detalhe-cliente.png)

**Objetivo:** contadores (atendimentos, total gasto, faltas), observações, histórico e atalho para agendar.
**API:** `GET /clients/:id`

### P6 – Novo cliente
![P6 – Novo cliente](P6-novo-cliente.png)

**Objetivo:** cadastrar ou editar um cliente da carteira.
**API:** `POST /clients`, `PUT /clients/:id`

### P7 – Resumo do mês
![P7 – Resumo](P7-resumo.png)

**Objetivo:** atendimentos de hoje e indicadores do mês: faturamento, concluídos, faltas, taxa de faltas, atendimentos por semana e serviços mais feitos.
**API:** `GET /dashboard/summary?month=AAAA-MM`

### P8 – Ajustes
![P8 – Ajustes](P8-ajustes.png)

**Objetivo:** menu de configurações, link público e sair da conta.
**API:** `GET /me`

### P9 – Serviços
![P9 – Serviços](P9-servicos.png)

**Objetivo:** lista dos serviços com duração e preço.
**API:** `GET /services`

### P10 – Cadastro de serviço
![P10 – Cadastro de serviço](P10-cadastro-servico.png)

**Objetivo:** criar, editar ou desativar um serviço.
**API:** `POST /services`, `PUT /services/:id`, `DELETE /services/:id`

### P11 – Horário de trabalho
![P11 – Horário de trabalho](P11-horario-trabalho.png)

**Objetivo:** definir os dias e horários de atendimento (os clientes só agendam dentro deles).
**API:** `GET /working-hours`, `PUT /working-hours`

### P12 – Meu perfil público
![P12 – Meu perfil público](P12-perfil-publico.png)

**Objetivo:** dados do negócio que os clientes veem e a opção de aparecer na busca.
**API:** `GET /me`, `PUT /me`

---

## Visão do cliente

Barra inferior: Início · Agendamentos · Perfil.

### C1 – Início
![C1 – Início](C1-inicio.png)

**Objetivo:** próximo horário, busca, filtro por categoria e lista de profissionais.
**API:** `GET /public/professionals?search=&profession=`, `GET /me/bookings?upcoming=true`

### C2 – Perfil do profissional
![C2 – Perfil do profissional](C2-perfil-profissional.png)

**Objetivo:** dados do negócio, horário de atendimento e serviços com botão "Agendar".
**API:** `GET /public/professionals/:id`

### C3 – Agendar
![C3 – Agendar](C3-agendar.png)

**Objetivo:** escolher o dia e um horário livre e confirmar.
**API:** `GET /public/professionals/:id/available-slots`, `POST /bookings`

### C4 – Agendamento confirmado
![C4 – Confirmado](C4-confirmado.png)

**Objetivo:** confirmar o horário marcado com local, serviço, data, horário e valor.
**API:** resposta do `POST /bookings`

### C5 – Meus agendamentos
![C5 – Meus agendamentos](C5-meus-agendamentos.png)

**Objetivo:** próximos horários (com cancelar e WhatsApp) e histórico (com "agendar de novo").
**API:** `GET /me/bookings?upcoming=`, `PATCH /bookings/:id/cancel`

### C6 – Meu perfil
![C6 – Meu perfil](C6-meu-perfil.png)

**Objetivo:** editar nome, telefone e e-mail e sair da conta.
**API:** `GET /me`, `PUT /me`
