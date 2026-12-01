import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { FastifyInstance } from 'fastify';
import { DateTime } from 'luxon';
import { buildApp } from '../src/app';
import { prisma } from '../src/lib/prisma';

const TZ = 'America/Sao_Paulo';

let app: FastifyInstance;

type Method = 'GET' | 'POST' | 'PUT' | 'PATCH' | 'DELETE';

async function call(method: Method, url: string, token?: string, payload?: unknown) {
  const res = await app.inject({
    method,
    url,
    headers: token ? { authorization: `Bearer ${token}` } : {},
    ...(payload !== undefined ? { payload: payload as object } : {}),
  });
  return { status: res.statusCode, body: res.body ? res.json() : null };
}

async function register(role: 'PROFESSIONAL' | 'CLIENT', email: string, phone: string) {
  const res = await call('POST', '/auth/register', undefined, {
    role,
    name: role === 'PROFESSIONAL' ? 'Profissional Teste' : 'Cliente Teste',
    email,
    phone,
    password: 'senha123',
    profession: role === 'PROFESSIONAL' ? 'Barbeiro' : undefined,
  });
  expect(res.status).toBe(201);
  return res.body as { token: string; user: { id: string; phone: string } };
}

/** Próximo dia útil (seg–sex) a pelo menos 7 dias de hoje, às HH:MM em São Paulo. */
function futureWeekday(time: string, extraDays = 0) {
  let day = DateTime.now().setZone(TZ).startOf('day').plus({ days: 7 + extraDays });
  while (day.weekday > 5) day = day.plus({ days: 1 });
  const [h, m] = time.split(':').map(Number);
  return day.set({ hour: h, minute: m });
}

let proA: { token: string; user: { id: string } };
let proB: { token: string; user: { id: string } };
let cli1: { token: string; user: { id: string; phone: string } };
let cli2: { token: string; user: { id: string; phone: string } };
let serviceA: { id: string; price: number };
let serviceB: { id: string };
let clientA: { id: string };

beforeAll(async () => {
  app = await buildApp();
  await app.ready();
  await prisma.appointment.deleteMany();
  await prisma.client.deleteMany();
  await prisma.service.deleteMany();
  await prisma.workingHour.deleteMany();
  await prisma.user.deleteMany();

  proA = await register('PROFESSIONAL', 'pro-a@teste.com', '11911110001');
  proB = await register('PROFESSIONAL', 'pro-b@teste.com', '11911110002');
  cli1 = await register('CLIENT', 'cli-1@teste.com', '(11) 91111-0003');
  cli2 = await register('CLIENT', 'cli-2@teste.com', '11911110004');

  serviceA = (await call('POST', '/services', proA.token, { name: 'Corte', durationMinutes: 30, price: 35 })).body;
  serviceB = (await call('POST', '/services', proB.token, { name: 'Barba', durationMinutes: 30, price: 25 })).body;
  clientA = (await call('POST', '/clients', proA.token, { name: 'Cliente da Carteira', phone: '11922220001' })).body;
});

afterAll(async () => {
  await app.close();
  await prisma.$disconnect();
});

describe('autenticação e perfis', () => {
  it('cadastro do profissional cria horário padrão e slug', async () => {
    const wh = await call('GET', '/working-hours', proA.token);
    expect(wh.status).toBe(200);
    expect(wh.body).toHaveLength(7);
    expect(wh.body[0]).toMatchObject({ weekday: 0, startTime: null });
    expect(wh.body[1]).toMatchObject({ weekday: 1, startTime: '09:00', endTime: '18:00' });
    expect(wh.body[6]).toMatchObject({ weekday: 6, startTime: '09:00', endTime: '13:00' });
    const me = await call('GET', '/me', proA.token);
    expect(me.body.slug).toBeTruthy();
    expect(me.body.role).toBe('PROFESSIONAL');
  });

  it('login retorna token e role; senha errada é 401', async () => {
    const ok = await call('POST', '/auth/login', undefined, { email: 'cli-1@teste.com', password: 'senha123' });
    expect(ok.status).toBe(200);
    expect(ok.body.user.role).toBe('CLIENT');
    expect(ok.body.user.phone).toBe('11911110003');
    const bad = await call('POST', '/auth/login', undefined, { email: 'cli-1@teste.com', password: 'errada' });
    expect(bad.status).toBe(401);
    expect(bad.body.message).toBeTruthy();
  });

  it('e-mail duplicado é 409', async () => {
    const res = await call('POST', '/auth/register', undefined, {
      role: 'CLIENT',
      name: 'Outro',
      email: 'cli-1@teste.com',
      phone: '11999999999',
      password: 'senha123',
    });
    expect(res.status).toBe(409);
  });

  it('token de usuário que não existe mais é 401', async () => {
    const ghost = app.jwt.sign({ sub: '00000000-0000-0000-0000-000000000000', role: 'CLIENT' });
    expect((await call('GET', '/me', ghost)).status).toBe(401);
  });

  it('sem token é 401', async () => {
    expect((await call('GET', '/services')).status).toBe(401);
    expect((await call('GET', '/me')).status).toBe(401);
  });

  it('cliente não acessa rotas de profissional (403)', async () => {
    expect((await call('GET', '/services', cli1.token)).status).toBe(403);
    expect((await call('GET', '/appointments', cli1.token)).status).toBe(403);
    expect((await call('GET', '/dashboard/summary', cli1.token)).status).toBe(403);
    expect((await call('GET', '/working-hours', cli1.token)).status).toBe(403);
  });

  it('profissional não acessa rotas de cliente (403)', async () => {
    expect((await call('GET', '/public/professionals', proA.token)).status).toBe(403);
    expect((await call('GET', '/me/bookings', proA.token)).status).toBe(403);
    expect((await call('POST', '/bookings', proA.token, {})).status).toBe(403);
  });
});

describe('atendimentos do profissional', () => {
  let apptId: string;

  it('cria atendimento com preço copiado do serviço e endsAt pela duração', async () => {
    const startsAt = futureWeekday('10:00');
    const res = await call('POST', '/appointments', proA.token, {
      clientId: clientA.id,
      serviceId: serviceA.id,
      startsAt: startsAt.toISO(),
    });
    expect(res.status).toBe(201);
    expect(res.body.price).toBe(35);
    expect(res.body.status).toBe('AGENDADO');
    expect(res.body.source).toBe('PROFISSIONAL');
    expect(new Date(res.body.endsAt).getTime()).toBe(startsAt.plus({ minutes: 30 }).toMillis());
    apptId = res.body.id;

    // Mudar o preço do serviço não altera o atendimento já criado.
    await call('PUT', `/services/${serviceA.id}`, proA.token, { price: 40 });
    const detail = await call('GET', `/appointments/${apptId}`, proA.token);
    expect(detail.body.price).toBe(35);
    await call('PUT', `/services/${serviceA.id}`, proA.token, { price: 35 });
  });

  it('conflito de horário é 409 e horário encostado é aceito', async () => {
    const conflict = await call('POST', '/appointments', proA.token, {
      clientId: clientA.id,
      serviceId: serviceA.id,
      startsAt: futureWeekday('10:15').toISO(),
    });
    expect(conflict.status).toBe(409);
    expect(conflict.body.message).toBe('Esse horário acabou de ser ocupado, escolha outro');

    const adjacent = await call('POST', '/appointments', proA.token, {
      clientId: clientA.id,
      serviceId: serviceA.id,
      startsAt: futureWeekday('10:30').toISO(),
    });
    expect(adjacent.status).toBe(201);
  });

  it('fora do expediente, dia fechado e passado são 422', async () => {
    const early = await call('POST', '/appointments', proA.token, {
      clientId: clientA.id,
      serviceId: serviceA.id,
      startsAt: futureWeekday('07:00').toISO(),
    });
    expect(early.status).toBe(422);

    let sunday = DateTime.now().setZone(TZ).startOf('day').plus({ days: 1 });
    while (sunday.weekday !== 7) sunday = sunday.plus({ days: 1 });
    const closed = await call('POST', '/appointments', proA.token, {
      clientId: clientA.id,
      serviceId: serviceA.id,
      startsAt: sunday.set({ hour: 10 }).toISO(),
    });
    expect(closed.status).toBe(422);

    const past = await call('POST', '/appointments', proA.token, {
      clientId: clientA.id,
      serviceId: serviceA.id,
      startsAt: DateTime.now().minus({ days: 1 }).toISO(),
    });
    expect(past.status).toBe(422);
  });

  it('horários livres não incluem os ocupados', async () => {
    const date = futureWeekday('00:00').toISODate();
    const res = await call('GET', `/appointments/available-slots?date=${date}&serviceId=${serviceA.id}`, proA.token);
    expect(res.status).toBe(200);
    const times = res.body.map((s: { time: string }) => s.time);
    expect(times[0]).toBe('09:00');
    expect(times).toContain('09:30');
    expect(times).not.toContain('09:45');
    expect(times).not.toContain('10:00');
    expect(times).not.toContain('10:45');
    expect(times).toContain('11:00');
    expect(times.at(-1)).toBe('17:30');
  });

  it('transições de status: concluir funciona, depois cancelar é 422', async () => {
    const done = await call('PATCH', `/appointments/${apptId}/status`, proA.token, { status: 'CONCLUIDO' });
    expect(done.status).toBe(200);
    expect(done.body.status).toBe('CONCLUIDO');
    const again = await call('PATCH', `/appointments/${apptId}/status`, proA.token, { status: 'CANCELADO' });
    expect(again.status).toBe(422);
    const invalid = await call('PATCH', `/appointments/${apptId}/status`, proA.token, { status: 'AGENDADO' });
    expect(invalid.status).toBe(400);
  });

  it('remarcar valida conflito e aceita horário livre', async () => {
    const created = await call('POST', '/appointments', proA.token, {
      clientId: clientA.id,
      serviceId: serviceA.id,
      startsAt: futureWeekday('14:00').toISO(),
    });
    const id = created.body.id;
    const conflict = await call('PUT', `/appointments/${id}`, proA.token, { startsAt: futureWeekday('10:00').toISO() });
    expect(conflict.status).toBe(409);
    const ok = await call('PUT', `/appointments/${id}`, proA.token, { startsAt: futureWeekday('15:00').toISO() });
    expect(ok.status).toBe(200);
    expect(new Date(ok.body.startsAt).getTime()).toBe(futureWeekday('15:00').toMillis());
  });

  it('faturamento do resumo soma só os concluídos', async () => {
    const month = futureWeekday('10:00').toFormat('yyyy-MM');
    const res = await call('GET', `/dashboard/summary?month=${month}`, proA.token);
    expect(res.status).toBe(200);
    expect(res.body.totals.completed).toBe(1);
    expect(res.body.totals.revenue).toBe(35);
    expect(res.body.totals.scheduled).toBeGreaterThanOrEqual(2);
  });

  it('detalhe do cliente traz histórico, total gasto e faltas', async () => {
    const res = await call('GET', `/clients/${clientA.id}`, proA.token);
    expect(res.status).toBe(200);
    expect(res.body.stats.totalSpent).toBe(35);
    expect(res.body.stats.noShows).toBe(0);
    expect(res.body.history.length).toBeGreaterThanOrEqual(3);
  });

  it('busca de clientes por nome e telefone', async () => {
    expect((await call('GET', '/clients?search=carteira', proA.token)).body).toHaveLength(1);
    expect((await call('GET', '/clients?search=2222', proA.token)).body).toHaveLength(1);
    expect((await call('GET', '/clients?search=inexistente', proA.token)).body).toHaveLength(0);
  });
});

describe('isolamento entre usuários (404)', () => {
  it('profissional B não vê dados do profissional A', async () => {
    const list = await call('GET', '/appointments', proA.token);
    const anyAppt = await prisma.appointment.findFirstOrThrow({ where: { professionalId: proA.user.id } });
    expect(list.status).toBe(200);
    expect((await call('GET', `/appointments/${anyAppt.id}`, proB.token)).status).toBe(404);
    expect((await call('PATCH', `/appointments/${anyAppt.id}/status`, proB.token, { status: 'CANCELADO' })).status).toBe(404);
    expect((await call('GET', `/clients/${clientA.id}`, proB.token)).status).toBe(404);
    expect((await call('PUT', `/clients/${clientA.id}`, proB.token, { name: 'Invasor' })).status).toBe(404);
    expect((await call('DELETE', `/clients/${clientA.id}`, proB.token)).status).toBe(404);
    expect((await call('PUT', `/services/${serviceA.id}`, proB.token, { price: 1 })).status).toBe(404);
    expect((await call('DELETE', `/services/${serviceA.id}`, proB.token)).status).toBe(404);
    expect((await call('GET', '/clients', proB.token)).body).toHaveLength(0);
  });

  it('profissional não agenda com cliente ou serviço de outro profissional', async () => {
    const res = await call('POST', '/appointments', proB.token, {
      clientId: clientA.id,
      serviceId: serviceB.id,
      startsAt: futureWeekday('10:00').toISO(),
    });
    expect(res.status).toBe(404);
  });
});

describe('agendamentos do cliente', () => {
  let bookingId: string;

  it('POST /bookings cria o Client na primeira vez e reaproveita nas seguintes', async () => {
    const first = await call('POST', '/bookings', cli1.token, {
      professionalId: proB.user.id,
      serviceId: serviceB.id,
      startsAt: futureWeekday('11:00').toISO(),
    });
    expect(first.status).toBe(201);
    expect(first.body.source).toBe('CLIENTE');
    expect(first.body.price).toBe(25);
    bookingId = first.body.id;

    const clients = await prisma.client.findMany({ where: { professionalId: proB.user.id } });
    expect(clients).toHaveLength(1);
    expect(clients[0]).toMatchObject({ userId: cli1.user.id, phone: '11911110003', name: 'Cliente Teste' });

    const second = await call('POST', '/bookings', cli1.token, {
      professionalId: proB.user.id,
      serviceId: serviceB.id,
      startsAt: futureWeekday('11:00', 1).toISO(),
    });
    expect(second.status).toBe(201);
    expect(second.body.clientId).toBe(first.body.clientId);
    expect(await prisma.client.count({ where: { professionalId: proB.user.id } })).toBe(1);
  });

  it('reaproveita pelo telefone o cliente já cadastrado pelo profissional', async () => {
    const existing = await call('POST', '/clients', proA.token, { name: 'Cadastrado pelo pro', phone: '11911110004' });
    expect(existing.status).toBe(201);
    const res = await call('POST', '/bookings', cli2.token, {
      professionalId: proA.user.id,
      serviceId: serviceA.id,
      startsAt: futureWeekday('16:00').toISO(),
    });
    expect(res.status).toBe(201);
    expect(res.body.clientId).toBe(existing.body.id);
    const linked = await prisma.client.findUniqueOrThrow({ where: { id: existing.body.id } });
    expect(linked.userId).toBe(cli2.user.id);
  });

  it('conflito ao agendar pelo cliente é 409', async () => {
    const res = await call('POST', '/bookings', cli2.token, {
      professionalId: proB.user.id,
      serviceId: serviceB.id,
      startsAt: futureWeekday('11:15').toISO(),
    });
    expect(res.status).toBe(409);
  });

  it('busca e perfil público mostram só listados e serviços ativos', async () => {
    const inactive = await call('POST', '/services', proB.token, { name: 'Antigo', durationMinutes: 30, price: 10 });
    await call('DELETE', `/services/${inactive.body.id}`, proB.token);
    const page = await call('GET', `/public/professionals/${proB.user.id}`, cli1.token);
    expect(page.status).toBe(200);
    expect(page.body.services.map((s: { name: string }) => s.name)).toEqual(['Barba']);
    expect(page.body.workingHours).toHaveLength(7);

    await call('PUT', '/me', proB.token, { listed: false });
    const search = await call('GET', '/public/professionals', cli1.token);
    expect(search.body.map((p: { id: string }) => p.id)).not.toContain(proB.user.id);
    expect((await call('GET', `/public/professionals/${proB.user.id}`, cli1.token)).status).toBe(404);
    await call('PUT', '/me', proB.token, { listed: true });
  });

  it('meus agendamentos lista só os do próprio cliente', async () => {
    const mine = await call('GET', '/me/bookings?upcoming=true', cli1.token);
    expect(mine.status).toBe(200);
    expect(mine.body).toHaveLength(2);
    expect(mine.body[0].professional.businessName).toBeTruthy();
    expect(mine.body[0].service.name).toBe('Barba');
    const other = await call('GET', '/me/bookings', cli2.token);
    expect(other.body.every((b: { id: string }) => b.id !== bookingId)).toBe(true);
  });

  it('cliente não cancela agendamento de outro (404)', async () => {
    expect((await call('PATCH', `/bookings/${bookingId}/cancel`, cli2.token)).status).toBe(404);
  });

  it('cliente cancela com mais de 2 h de antecedência', async () => {
    const res = await call('PATCH', `/bookings/${bookingId}/cancel`, cli1.token);
    expect(res.status).toBe(200);
    expect(res.body.status).toBe('CANCELADO');
  });

  it('cliente não cancela com menos de 2 h (422)', async () => {
    const client = await prisma.client.findFirstOrThrow({ where: { professionalId: proB.user.id, userId: cli1.user.id } });
    const soon = new Date(Date.now() + 60 * 60_000);
    const appt = await prisma.appointment.create({
      data: {
        professionalId: proB.user.id,
        clientId: client.id,
        serviceId: serviceB.id,
        startsAt: soon,
        endsAt: new Date(soon.getTime() + 30 * 60_000),
        price: 25,
        source: 'CLIENTE',
      },
    });
    const res = await call('PATCH', `/bookings/${appt.id}/cancel`, cli1.token);
    expect(res.status).toBe(422);
    expect(res.body.message).toContain('2 horas');
  });
});
