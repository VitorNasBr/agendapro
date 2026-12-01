/**
 * Seed com dados fictícios para demonstração.
 * Datas relativas ao dia em que o seed roda (mês passado até as próximas 2 semanas).
 */
import 'dotenv/config';
import { PrismaClient, AppointmentStatus, AppointmentSource, Client } from '@prisma/client';
import bcrypt from 'bcryptjs';
import { DateTime } from 'luxon';

const prisma = new PrismaClient();
const TZ = 'America/Sao_Paulo';

type Hours = { weekday: number; startTime: string | null; endTime: string | null }[];

function hours(spec: Record<number, [string, string] | null>): Hours {
  return [0, 1, 2, 3, 4, 5, 6].map((weekday) => {
    const h = spec[weekday];
    return { weekday, startTime: h ? h[0] : null, endTime: h ? h[1] : null };
  });
}

const toMin = (t: string) => Number(t.slice(0, 2)) * 60 + Number(t.slice(3, 5));

async function main() {
  await prisma.appointment.deleteMany();
  await prisma.client.deleteMany();
  await prisma.service.deleteMany();
  await prisma.workingHour.deleteMany();
  await prisma.user.deleteMany();

  const passwordHash = await bcrypt.hash('demo123', 10);

  const barberHours = hours({
    1: ['09:00', '18:00'],
    2: ['09:00', '18:00'],
    3: ['09:00', '18:00'],
    4: ['09:00', '18:00'],
    5: ['09:00', '20:00'],
    6: ['08:00', '14:00'],
    0: null,
  });

  const vitor = await prisma.user.create({
    data: {
      role: 'PROFESSIONAL',
      name: 'Vitor Barbosa',
      email: 'demo@agendapro.com',
      phone: '11900000100',
      passwordHash,
      businessName: 'Barbearia do Vitor',
      profession: 'Barbeiro',
      address: 'Rua Exemplo, 123 - Centro',
      about: 'Cortes clássicos e modernos, barba na toalha quente. Atendimento com hora marcada.',
      slug: 'barbearia-do-vitor',
      workingHours: { create: barberHours },
      services: {
        create: [
          { name: 'Corte', durationMinutes: 30, price: 35 },
          { name: 'Corte + barba', durationMinutes: 45, price: 55 },
          { name: 'Barba', durationMinutes: 30, price: 25 },
          { name: 'Sobrancelha', durationMinutes: 15, price: 15 },
        ],
      },
    },
    include: { services: true },
  });

  const ana = await prisma.user.create({
    data: {
      role: 'PROFESSIONAL',
      name: 'Ana Martins',
      email: 'ana@agendapro.com',
      phone: '11900000200',
      passwordHash,
      businessName: 'Studio Ana Unhas',
      profession: 'Manicure',
      address: 'Avenida Fictícia, 45 - Vila Nova',
      about: 'Manicure e pedicure com materiais esterilizados.',
      slug: 'studio-ana-unhas',
      workingHours: {
        create: hours({ 2: ['09:00', '18:00'], 3: ['09:00', '18:00'], 4: ['09:00', '18:00'], 5: ['09:00', '18:00'], 6: ['09:00', '15:00'] }),
      },
      services: {
        create: [
          { name: 'Pé e mão', durationMinutes: 60, price: 50 },
          { name: 'Mão', durationMinutes: 40, price: 30 },
          { name: 'Pé', durationMinutes: 40, price: 35 },
          { name: 'Esmaltação em gel', durationMinutes: 90, price: 80 },
        ],
      },
    },
    include: { services: true },
  });

  await prisma.user.create({
    data: {
      role: 'PROFESSIONAL',
      name: 'Beatriz Souza',
      email: 'bia@agendapro.com',
      phone: '11900000300',
      passwordHash,
      businessName: 'Clínica Pele Bela',
      profession: 'Esteticista',
      address: 'Rua Modelo, 900 - Jardim',
      about: 'Tratamentos faciais e corporais.',
      slug: 'clinica-pele-bela',
      workingHours: {
        create: hours({ 1: ['10:00', '19:00'], 2: ['10:00', '19:00'], 3: ['10:00', '19:00'], 4: ['10:00', '19:00'], 5: ['10:00', '19:00'] }),
      },
      services: {
        create: [
          { name: 'Limpeza de pele', durationMinutes: 60, price: 120 },
          { name: 'Massagem relaxante', durationMinutes: 60, price: 100 },
          { name: 'Drenagem linfática', durationMinutes: 50, price: 90 },
          { name: 'Design de sobrancelha', durationMinutes: 30, price: 80 },
        ],
      },
    },
  });

  const marcosUser = await prisma.user.create({
    data: {
      role: 'CLIENT',
      name: 'Marcos Lima',
      email: 'cliente@agendapro.com',
      phone: '11900000004',
      passwordHash,
    },
  });

  const clientNames = [
    'Carlos Silva',
    'João Pereira',
    'Lucas Andrade',
    'Marcos Lima',
    'Pedro Costa',
    'Rafael Souza',
    'Thiago Martins',
    'Vinícius Rocha',
  ];
  const clients: Client[] = [];
  for (const [i, name] of clientNames.entries()) {
    const isMarcos = name === 'Marcos Lima';
    clients.push(
      await prisma.client.create({
        data: {
          professionalId: vitor.id,
          name,
          phone: isMarcos ? marcosUser.phone : `1190000000${i + 1}`,
          userId: isMarcos ? marcosUser.id : null,
          notes: isMarcos ? 'Prefere máquina 2 na lateral.' : i === 0 ? 'Gosta de conversar sobre futebol.' : null,
        },
      }),
    );
  }
  const C = Object.fromEntries(clientNames.map((n, i) => [n.split(' ')[0], clients[i]]));
  const S = Object.fromEntries(vitor.services.map((s) => [s.name, s]));

  const now = DateTime.now().setZone(TZ);
  const today = now.startOf('day');
  const taken = new Map<string, { start: number; end: number }[]>();

  /** Coloca o atendimento num dia útil e horário livre dentro do expediente. */
  function place(offset: number, time: string, duration: number, wh: Hours, owner: string) {
    let day = today.plus({ days: offset });
    while (!wh[day.weekday % 7].startTime) day = day.plus({ days: 1 });
    const { startTime, endTime } = wh[day.weekday % 7];
    const open = toMin(startTime!);
    const close = toMin(endTime!);
    const key = `${owner}:${day.toISODate()}`;
    const busy = taken.get(key) ?? [];
    let start = Math.max(toMin(time), open);
    if (start + duration > close) start = open;
    while (busy.some((b) => start < b.end && b.start < start + duration) || start + duration > close) start += 15;
    busy.push({ start, end: start + duration });
    taken.set(key, busy);
    return day.plus({ minutes: start });
  }

  type Spec = [number, string, string, string, AppointmentStatus?, AppointmentSource?];
  const specs: Spec[] = [
    [-28, '10:00', 'Carlos', 'Corte'],
    [-27, '11:00', 'Marcos', 'Barba', 'CONCLUIDO', 'CLIENTE'],
    [-25, '09:00', 'João', 'Corte + barba'],
    [-24, '14:00', 'Lucas', 'Corte', 'FALTOU'],
    [-22, '10:00', 'Pedro', 'Barba'],
    [-21, '15:00', 'Rafael', 'Corte + barba', 'CANCELADO'],
    [-20, '16:00', 'Marcos', 'Corte + barba', 'FALTOU', 'CLIENTE'],
    [-18, '09:30', 'Thiago', 'Corte'],
    [-17, '11:00', 'Vinícius', 'Sobrancelha'],
    [-14, '10:00', 'Carlos', 'Corte + barba'],
    [-13, '14:00', 'João', 'Corte'],
    [-11, '09:00', 'Lucas', 'Barba'],
    [-10, '16:00', 'Rafael', 'Corte'],
    [-7, '10:00', 'Marcos', 'Corte', 'CONCLUIDO', 'CLIENTE'],
    [-6, '11:00', 'Pedro', 'Corte + barba'],
    [-4, '15:00', 'Thiago', 'Barba', 'FALTOU'],
    [-3, '09:00', 'Vinícius', 'Corte'],
    [-1, '10:00', 'Carlos', 'Sobrancelha'],
    [0, '09:00', 'Carlos', 'Corte'],
    [0, '10:00', 'Marcos', 'Corte + barba', undefined, 'CLIENTE'],
    [0, '11:00', 'João', 'Barba'],
    [0, '14:00', 'Rafael', 'Corte + barba'],
    [0, '16:30', 'Lucas', 'Corte'],
    [1, '15:00', 'Marcos', 'Corte + barba', undefined, 'CLIENTE'],
    [2, '10:00', 'Pedro', 'Corte'],
    [3, '11:00', 'Thiago', 'Corte + barba', 'CANCELADO'],
    [5, '09:00', 'Vinícius', 'Barba'],
    [8, '14:00', 'João', 'Corte'],
    [10, '10:00', 'Rafael', 'Corte'],
    [13, '15:00', 'Carlos', 'Corte + barba'],
  ];

  for (const [offset, time, clientKey, serviceName, status, source] of specs) {
    const service = S[serviceName];
    const start = place(offset, time, service.durationMinutes, barberHours, vitor.id);
    const isPast = start < now;
    await prisma.appointment.create({
      data: {
        professionalId: vitor.id,
        clientId: C[clientKey].id,
        serviceId: service.id,
        startsAt: start.toJSDate(),
        endsAt: start.plus({ minutes: service.durationMinutes }).toJSDate(),
        price: service.price,
        status: status ?? (isPast ? 'CONCLUIDO' : 'AGENDADO'),
        source: source ?? 'PROFISSIONAL',
        notes: clientKey === 'Marcos' && offset === 0 ? 'Prefere máquina 2 na lateral.' : null,
      },
    });
  }

  // Histórico do Marcos com outra profissional (aparece em "Últimos atendimentos" do cliente).
  const anaHours = await prisma.workingHour.findMany({ where: { userId: ana.id }, orderBy: { weekday: 'asc' } });
  const marcosAtAna = await prisma.client.create({
    data: { professionalId: ana.id, userId: marcosUser.id, name: marcosUser.name, phone: marcosUser.phone },
  });
  const peMao = ana.services.find((s) => s.name === 'Pé e mão')!;
  const start = place(-15, '10:00', peMao.durationMinutes, anaHours, ana.id);
  await prisma.appointment.create({
    data: {
      professionalId: ana.id,
      clientId: marcosAtAna.id,
      serviceId: peMao.id,
      startsAt: start.toJSDate(),
      endsAt: start.plus({ minutes: peMao.durationMinutes }).toJSDate(),
      price: peMao.price,
      status: 'CONCLUIDO',
      source: 'CLIENTE',
    },
  });

  const total = await prisma.appointment.count();
  console.log(`Seed concluído: 3 profissionais, 1 cliente com conta, ${clients.length} clientes na barbearia, ${total} atendimentos.`);
  console.log('Profissional: demo@agendapro.com / demo123');
  console.log('Cliente:      cliente@agendapro.com / demo123');
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
