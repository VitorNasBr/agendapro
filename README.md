# AgendaPro

**Agenda de atendimentos para profissionais autônomos de serviços e para os clientes deles.**

Projeto semestral de Programação para Dispositivos Móveis (USCS): app mobile em **Flutter** que consome uma **API REST própria** (Node.js + Fastify + PostgreSQL).

## Problema

Muitos autônomos (barbeiros, cabeleireiros, manicures, esteticistas, personal trainers…) controlam os horários pelo WhatsApp, por caderno ou de cabeça. Isso gera horários duplicados, esquecimentos, clientes que faltam sem aviso, falta de histórico do cliente e nenhuma visão de quanto faturaram no mês. O cliente, por sua vez, precisa mandar mensagem e esperar resposta só para saber se há horário livre.

## Objetivo

Organizar a agenda do profissional e permitir que o cliente encontre um profissional e agende sozinho, sem conflito de horários.

## Dois perfis no mesmo app

| | **Profissional** | **Cliente** |
|---|---|---|
| Objetivo | Organizar a agenda e o negócio | Encontrar um profissional e agendar sozinho |
| O que faz | Agenda do dia; cria, conclui, cancela e remarca atendimentos; marca faltas; gerencia clientes, serviços, horário de trabalho e perfil público; vê o resumo do mês | Busca profissionais, vê serviços e preços, escolhe dia e horário livre, acompanha e cancela os próprios agendamentos |
| Navegação | Agenda · Clientes · Resumo · Ajustes | Início · Agendamentos · Perfil |

No cadastro o usuário escolhe "Profissional" ou "Cliente"; depois do login o app abre a visão certa.

**Regras principais:** sem sobreposição de horários do mesmo profissional, agendamento só dentro do horário de trabalho e nunca no passado, horários livres de 15 em 15 minutos, preço copiado do serviço no momento do agendamento, faturamento só com atendimentos concluídos e cancelamento pelo cliente até 2 horas antes.

## Integrantes

| Nome | RA |
|---|---|
| Ana Luiza Lourenço da Silva | 817978-5 |
| Arthur Rodrigues da Silva | 817844-0 |
| Giovanna de Oliveira Tamos | 816435-9 |
| Raphael Ramos Carneiro | 818427-4 |
| Vitor Medina do Nascimento | 817325-1 |

## Requisitos atendidos

| # | Requisito | Onde é atendido |
|---|---|---|
| R1 | App mobile para auxiliar/otimizar atividades do dia a dia ou do trabalho (não recreativo) | Agenda de atendimentos para profissionais autônomos ([Problema](#problema)) |
| R2 | Desenvolvido obrigatoriamente em Flutter | [`/mobile`](mobile) |
| R3 | Protótipo de baixa fidelidade com no mínimo 3 telas que consomem APIs do projeto | [`/docs/prototipo`](docs/prototipo) (20 telas, 18 consomem a API) + API em [`/api`](api) ([endpoints](docs/api.md)) |
| R4 | Grupo de até 5 integrantes | [Integrantes](#integrantes) |
| R5 | Entrega pelo link de um repositório público no GitHub | Este repositório |

## Tecnologias

- **App (`/mobile`):** Flutter (Dart 3), Material 3, `flutter_riverpod` (estado), `go_router` (rotas), `dio` (HTTP), `flutter_secure_storage` (token JWT), `intl` (datas e moeda em pt-BR), `table_calendar` (faixa da semana), `url_launcher` (WhatsApp).
- **API (`/api`):** Node.js + TypeScript, Fastify, Prisma, PostgreSQL, `@fastify/jwt`, `bcryptjs`, `zod`, `luxon` (fuso `America/Sao_Paulo`), Swagger (`@fastify/swagger` + `@fastify/swagger-ui`), testes com `vitest`.
- **Banco:** PostgreSQL 16 via Docker Compose.

## Estrutura

```
agendapro/
├── api/                  Backend REST (Fastify + Prisma)
│   ├── prisma/           schema, migrations e seed
│   ├── src/routes/       rotas da API
│   ├── src/services/     regras de negócio
│   └── test/             testes (vitest)
├── mobile/               App Flutter
│   └── lib/              core, models, services, providers, features, widgets
├── docs/
│   ├── prototipo/        protótipo de baixa fidelidade (imagens + explicação)
│   ├── api.md            lista de endpoints
│   └── decisoes.md       decisões de implementação
└── docker-compose.yml    PostgreSQL
```

## Como rodar

Pré-requisitos: Node.js 20+, Docker, Flutter (com um emulador Android ou celular).

### 1. Banco de dados

```bash
docker compose up -d
```

### 2. API

```bash
cd api
cp .env.example .env        # no Windows (PowerShell): Copy-Item .env.example .env
npm i
npx prisma migrate dev
npm run seed
npm run dev
```

A API sobe em `http://localhost:3333` (escuta em `0.0.0.0`, acessível pelo emulador e pelo celular na mesma rede).

- Documentação Swagger: **http://localhost:3333/docs**
- Testes: `npm test` (usa o banco `agendapro_test` no mesmo Postgres do Docker)

### 3. App

```bash
cd mobile
flutter pub get
flutter run --dart-define=API_URL=http://10.0.2.2:3333
```

- `10.0.2.2` é o endereço do computador visto pelo **emulador Android** (é o padrão, então o `--dart-define` é opcional nesse caso).
- Celular físico: use o IP do computador na rede, ex.: `--dart-define=API_URL=http://192.168.0.10:3333`.
- Navegador (Chrome/Edge): `flutter run -d chrome --dart-define=API_URL=http://localhost:3333`.
- Verificações: `flutter analyze` e `flutter test`.

## Credenciais de teste (seed)

| Perfil | E-mail | Senha |
|---|---|---|
| Profissional (Barbearia do Vitor) | `demo@agendapro.com` | `demo123` |
| Cliente (Marcos Lima) | `cliente@agendapro.com` | `demo123` |

O seed também cria mais 2 profissionais (Studio Ana Unhas e Clínica Pele Bela, senha `demo123`), 4 serviços por profissional, 8 clientes na barbearia e cerca de 30 atendimentos entre o mês passado e as próximas 2 semanas. Todos os dados são fictícios. Rodar `npm run seed` de novo recria tudo com datas a partir do dia atual.

## Links

- Protótipo (imagens e endpoints por tela): [`docs/prototipo`](docs/prototipo)
- Swagger (com a API rodando): http://localhost:3333/docs
- Endpoints: [`docs/api.md`](docs/api.md)

## Prints do app

| Agenda do dia (profissional) | Novo atendimento | Resumo do mês | Agendar (cliente) |
|---|---|---|---|
| <img src="docs/screenshots/p1-agenda.png" width="200" alt="Agenda do dia"> | <img src="docs/screenshots/p2-novo-atendimento.png" width="200" alt="Novo atendimento"> | <img src="docs/screenshots/p7-resumo.png" width="200" alt="Resumo do mês"> | <img src="docs/screenshots/c3-agendar.png" width="200" alt="Agendar"> |

Todas as 20 telas: [`docs/screenshots/`](docs/screenshots).

## Fora do escopo desta versão

Aparecem no protótipo, mas no app mostram "Em breve": alterar senha, trocar foto (o app usa avatar com iniciais), copiar o link público / página web `agendapro.app/<slug>`, "Como chegar" (mapa) e lembretes/notificações push.
