import { Prisma, PrismaClient } from '@prisma/client';
import { prisma } from '../lib/prisma';
import { AppError, notFound, unprocessable } from '../lib/errors';
import { startOfLocalDay, toLocal } from '../lib/time';
import {
  BLOCKING_STATUSES,
  Status,
  availableSlots,
  canTransition,
  computeEndsAt,
  validateSlot,
} from './scheduling';

type Tx = Prisma.TransactionClient | PrismaClient;

export const appointmentInclude = {
  client: { select: { id: true, name: true, phone: true, userId: true } },
  service: { select: { id: true, name: true, durationMinutes: true } },
  professional: { select: { id: true, name: true, businessName: true, phone: true, address: true } },
} satisfies Prisma.AppointmentInclude;

type AppointmentWithRelations = Prisma.AppointmentGetPayload<{ include: typeof appointmentInclude }>;

export function serializeAppointment(a: AppointmentWithRelations) {
  return {
    id: a.id,
    professionalId: a.professionalId,
    clientId: a.clientId,
    serviceId: a.serviceId,
    startsAt: a.startsAt.toISOString(),
    endsAt: a.endsAt.toISOString(),
    price: Number(a.price),
    status: a.status,
    source: a.source,
    notes: a.notes,
    createdAt: a.createdAt.toISOString(),
    client: { ...a.client, hasAccount: a.client.userId !== null },
    service: a.service,
    professional: a.professional,
  };
}

async function busyIntervals(tx: Tx, professionalId: string, from: Date, to: Date, ignoreId?: string) {
  return tx.appointment.findMany({
    where: {
      professionalId,
      status: { in: BLOCKING_STATUSES },
      startsAt: { lt: to },
      endsAt: { gt: from },
      ...(ignoreId ? { id: { not: ignoreId } } : {}),
    },
    select: { startsAt: true, endsAt: true },
  });
}

/** Horários livres de um profissional para um serviço numa data (YYYY-MM-DD). */
export async function findAvailableSlots(professionalId: string, serviceId: string, date: string, now = new Date()) {
  const service = await prisma.service.findFirst({ where: { id: serviceId, userId: professionalId, active: true } });
  if (!service) throw notFound('Serviço não encontrado');

  const day = startOfLocalDay(date);
  if (!day.isValid) throw new AppError(400, 'Data inválida, use o formato AAAA-MM-DD');

  const [workingHours, existing] = await Promise.all([
    prisma.workingHour.findMany({ where: { userId: professionalId } }),
    busyIntervals(prisma, professionalId, day.toJSDate(), day.plus({ days: 1 }).toJSDate()),
  ]);

  return availableSlots({ date, durationMinutes: service.durationMinutes, workingHours, existing, now }).map((d) => ({
    startsAt: d.toISOString(),
    time: toLocal(d).toFormat('HH:mm'),
  }));
}

/**
 * Cria um atendimento validando passado, expediente e conflito.
 * Usa um lock por profissional na transação para evitar dois agendamentos no mesmo horário.
 */
export async function createAppointment(input: {
  professionalId: string;
  clientId: string;
  serviceId: string;
  startsAt: Date;
  notes?: string | null;
  source: 'PROFISSIONAL' | 'CLIENTE';
  now?: Date;
}) {
  const now = input.now ?? new Date();
  return prisma.$transaction(async (tx) => {
    await tx.$executeRaw`SELECT pg_advisory_xact_lock(hashtext(${input.professionalId}))`;

    const service = await tx.service.findFirst({
      where: { id: input.serviceId, userId: input.professionalId, active: true },
    });
    if (!service) throw notFound('Serviço não encontrado');

    const interval = { startsAt: input.startsAt, endsAt: computeEndsAt(input.startsAt, service.durationMinutes) };
    const [workingHours, existing] = await Promise.all([
      tx.workingHour.findMany({ where: { userId: input.professionalId } }),
      busyIntervals(tx, input.professionalId, interval.startsAt, interval.endsAt),
    ]);
    validateSlot({ interval, now, workingHours, existing });

    return tx.appointment.create({
      data: {
        professionalId: input.professionalId,
        clientId: input.clientId,
        serviceId: service.id,
        startsAt: interval.startsAt,
        endsAt: interval.endsAt,
        price: service.price,
        source: input.source,
        notes: input.notes ?? null,
      },
      include: appointmentInclude,
    });
  });
}

/** Remarca um atendimento AGENDADO (opcionalmente trocando o serviço). */
export async function rescheduleAppointment(input: {
  professionalId: string;
  appointmentId: string;
  startsAt: Date;
  serviceId?: string;
  notes?: string | null;
  now?: Date;
}) {
  const now = input.now ?? new Date();
  return prisma.$transaction(async (tx) => {
    await tx.$executeRaw`SELECT pg_advisory_xact_lock(hashtext(${input.professionalId}))`;

    const current = await tx.appointment.findFirst({
      where: { id: input.appointmentId, professionalId: input.professionalId },
    });
    if (!current) throw notFound('Atendimento não encontrado');
    if (current.status !== 'AGENDADO') throw unprocessable('Só é possível remarcar atendimentos agendados');

    const serviceId = input.serviceId ?? current.serviceId;
    const service = await tx.service.findFirst({ where: { id: serviceId, userId: input.professionalId } });
    if (!service) throw notFound('Serviço não encontrado');

    const interval = { startsAt: input.startsAt, endsAt: computeEndsAt(input.startsAt, service.durationMinutes) };
    const [workingHours, existing] = await Promise.all([
      tx.workingHour.findMany({ where: { userId: input.professionalId } }),
      busyIntervals(tx, input.professionalId, interval.startsAt, interval.endsAt, current.id),
    ]);
    validateSlot({ interval, now, workingHours, existing });

    return tx.appointment.update({
      where: { id: current.id },
      data: {
        startsAt: interval.startsAt,
        endsAt: interval.endsAt,
        serviceId: service.id,
        price: serviceId === current.serviceId ? current.price : service.price,
        ...(input.notes !== undefined ? { notes: input.notes } : {}),
      },
      include: appointmentInclude,
    });
  });
}

export async function changeStatus(professionalId: string, appointmentId: string, to: Status) {
  const current = await prisma.appointment.findFirst({ where: { id: appointmentId, professionalId } });
  if (!current) throw notFound('Atendimento não encontrado');
  if (!canTransition(current.status, to)) {
    throw unprocessable(`Não é possível mudar o status de ${current.status} para ${to}`);
  }
  return prisma.appointment.update({ where: { id: current.id }, data: { status: to }, include: appointmentInclude });
}
