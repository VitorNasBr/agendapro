import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { prisma } from '../lib/prisma';
import { badRequest, notFound } from '../lib/errors';
import { doc, idParams } from '../lib/docs';
import { DateTime } from 'luxon';
import { TZ, startOfLocalDay } from '../lib/time';
import { dateOnly, isoDateTime, optionalText } from '../lib/validators';
import { requireProfessional } from '../plugins/auth';
import {
  appointmentInclude,
  changeStatus,
  createAppointment,
  findAvailableSlots,
  rescheduleAppointment,
  serializeAppointment,
} from '../services/appointments';

const rangeQuery = z.object({
  from: z.string().optional().describe('AAAA-MM-DD ou ISO 8601 (padrão: hoje)'),
  to: z.string().optional().describe('AAAA-MM-DD (inclusivo) ou ISO 8601 (padrão: from + 1 dia)'),
});

const slotsQuery = z.object({ date: dateOnly, serviceId: z.string().uuid('Serviço inválido') });

const createBody = z.object({
  clientId: z.string().uuid('Cliente inválido'),
  serviceId: z.string().uuid('Serviço inválido'),
  startsAt: isoDateTime,
  notes: optionalText(500),
});

const statusBody = z.object({ status: z.enum(['CONCLUIDO', 'CANCELADO', 'FALTOU']) });

const rescheduleBody = z.object({
  startsAt: isoDateTime,
  serviceId: z.string().uuid('Serviço inválido').optional(),
  notes: optionalText(500),
});

const isDateOnly = (v: string) => /^\d{4}-\d{2}-\d{2}$/.test(v);

function parseBoundary(value: string, isEnd: boolean): Date {
  if (isDateOnly(value)) {
    const day = startOfLocalDay(value);
    if (!day.isValid) throw badRequest('Data inválida');
    return (isEnd ? day.plus({ days: 1 }) : day).toJSDate();
  }
  const d = new Date(value);
  if (Number.isNaN(d.getTime())) throw badRequest('Data inválida');
  return d;
}

export async function appointmentRoutes(app: FastifyInstance) {
  app.addHook('onRequest', requireProfessional);

  app.get(
    '/appointments',
    doc({ tag: 'Profissional', summary: 'Agenda do período', querystring: rangeQuery }),
    async (request) => {
      const q = rangeQuery.parse(request.query);
      const from = q.from ? parseBoundary(q.from, false) : DateTime.now().setZone(TZ).startOf('day').toJSDate();
      const to = q.to ? parseBoundary(q.to, true) : new Date(from.getTime() + 86_400_000);
      const list = await prisma.appointment.findMany({
        where: { professionalId: request.user.sub, startsAt: { gte: from, lt: to } },
        orderBy: { startsAt: 'asc' },
        include: appointmentInclude,
      });
      return list.map(serializeAppointment);
    },
  );

  app.get(
    '/appointments/available-slots',
    doc({ tag: 'Profissional', summary: 'Horários livres (de 15 em 15 min) para um serviço numa data', querystring: slotsQuery }),
    async (request) => {
      const q = slotsQuery.parse(request.query);
      return findAvailableSlots(request.user.sub, q.serviceId, q.date);
    },
  );

  app.get(
    '/appointments/:id',
    doc({ tag: 'Profissional', summary: 'Detalhe do atendimento', params: idParams }),
    async (request) => {
      const { id } = idParams.parse(request.params);
      const appt = await prisma.appointment.findFirst({
        where: { id, professionalId: request.user.sub },
        include: appointmentInclude,
      });
      if (!appt) throw notFound('Atendimento não encontrado');
      return serializeAppointment(appt);
    },
  );

  app.post(
    '/appointments',
    doc({
      tag: 'Profissional',
      summary: 'Cria um atendimento',
      description: 'Conflito de horário retorna 409; passado ou fora do expediente retorna 422.',
      body: createBody,
    }),
    async (request, reply) => {
      const body = createBody.parse(request.body);
      const client = await prisma.client.findFirst({ where: { id: body.clientId, professionalId: request.user.sub } });
      if (!client) throw notFound('Cliente não encontrado');
      const appt = await createAppointment({
        professionalId: request.user.sub,
        clientId: client.id,
        serviceId: body.serviceId,
        startsAt: body.startsAt,
        notes: body.notes,
        source: 'PROFISSIONAL',
      });
      return reply.status(201).send(serializeAppointment(appt));
    },
  );

  app.patch(
    '/appointments/:id/status',
    doc({ tag: 'Profissional', summary: 'Conclui, cancela ou marca falta', params: idParams, body: statusBody }),
    async (request) => {
      const { id } = idParams.parse(request.params);
      const { status } = statusBody.parse(request.body);
      return serializeAppointment(await changeStatus(request.user.sub, id, status));
    },
  );

  app.put(
    '/appointments/:id',
    doc({ tag: 'Profissional', summary: 'Remarca um atendimento agendado', params: idParams, body: rescheduleBody }),
    async (request) => {
      const { id } = idParams.parse(request.params);
      const body = rescheduleBody.parse(request.body);
      const appt = await rescheduleAppointment({
        professionalId: request.user.sub,
        appointmentId: id,
        startsAt: body.startsAt,
        serviceId: body.serviceId,
        notes: body.notes,
      });
      return serializeAppointment(appt);
    },
  );
}
