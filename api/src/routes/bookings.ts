import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { prisma } from '../lib/prisma';
import { notFound, unprocessable } from '../lib/errors';
import { doc, idParams } from '../lib/docs';
import { isoDateTime } from '../lib/validators';
import { requireClient } from '../plugins/auth';
import { appointmentInclude, createAppointment, serializeAppointment } from '../services/appointments';
import { canClientCancel } from '../services/scheduling';

const bookingBody = z.object({
  professionalId: z.string().uuid('Profissional inválido'),
  serviceId: z.string().uuid('Serviço inválido'),
  startsAt: isoDateTime,
});

const myBookingsQuery = z.object({
  upcoming: z.enum(['true', 'false']).optional().describe('true = próximos, false = histórico, ausente = todos'),
});

/**
 * Regra 11: acha o registro Client do usuário na carteira do profissional,
 * reaproveita pelo telefone ou cria um novo.
 */
export async function findOrCreateClientLink(professionalId: string, userId: string) {
  const user = await prisma.user.findUniqueOrThrow({ where: { id: userId } });
  const linked = await prisma.client.findFirst({ where: { professionalId, userId } });
  if (linked) return linked;

  const byPhone = await prisma.client.findUnique({
    where: { professionalId_phone: { professionalId, phone: user.phone } },
  });
  if (byPhone) return prisma.client.update({ where: { id: byPhone.id }, data: { userId } });

  return prisma.client.create({ data: { professionalId, userId, name: user.name, phone: user.phone } });
}

export async function bookingRoutes(app: FastifyInstance) {
  app.addHook('onRequest', requireClient);

  app.post(
    '/bookings',
    doc({
      tag: 'Cliente',
      summary: 'Agenda um horário com um profissional',
      description: 'Cria ou liga o cliente na carteira do profissional. Conflito retorna 409.',
      body: bookingBody,
    }),
    async (request, reply) => {
      const body = bookingBody.parse(request.body);
      const pro = await prisma.user.findFirst({ where: { id: body.professionalId, role: 'PROFESSIONAL', listed: true } });
      if (!pro) throw notFound('Profissional não encontrado');
      const service = await prisma.service.findFirst({ where: { id: body.serviceId, userId: pro.id, active: true } });
      if (!service) throw notFound('Serviço não encontrado');

      const client = await findOrCreateClientLink(pro.id, request.user.sub);
      const appt = await createAppointment({
        professionalId: pro.id,
        clientId: client.id,
        serviceId: service.id,
        startsAt: body.startsAt,
        source: 'CLIENTE',
      });
      return reply.status(201).send(serializeAppointment(appt));
    },
  );

  app.get(
    '/me/bookings',
    doc({ tag: 'Cliente', summary: 'Meus agendamentos (próximos ou histórico)', querystring: myBookingsQuery }),
    async (request) => {
      const { upcoming } = myBookingsQuery.parse(request.query);
      const now = new Date();
      const base = { client: { userId: request.user.sub } };
      const where =
        upcoming === 'true'
          ? { ...base, status: 'AGENDADO' as const, startsAt: { gte: now } }
          : upcoming === 'false'
            ? { ...base, OR: [{ status: { not: 'AGENDADO' as const } }, { startsAt: { lt: now } }] }
            : base;
      const list = await prisma.appointment.findMany({
        where,
        orderBy: { startsAt: upcoming === 'true' ? 'asc' : 'desc' },
        include: appointmentInclude,
      });
      return list.map(serializeAppointment);
    },
  );

  app.patch(
    '/bookings/:id/cancel',
    doc({ tag: 'Cliente', summary: 'Cancela um agendamento (até 2 horas antes)', params: idParams }),
    async (request) => {
      const { id } = idParams.parse(request.params);
      const appt = await prisma.appointment.findFirst({ where: { id, client: { userId: request.user.sub } } });
      if (!appt) throw notFound('Agendamento não encontrado');
      if (appt.status !== 'AGENDADO') throw unprocessable('Este agendamento não pode mais ser cancelado');
      if (!canClientCancel(appt.startsAt, new Date())) {
        throw unprocessable('O cancelamento só é permitido até 2 horas antes do horário');
      }
      const updated = await prisma.appointment.update({
        where: { id },
        data: { status: 'CANCELADO' },
        include: appointmentInclude,
      });
      return serializeAppointment(updated);
    },
  );
}
