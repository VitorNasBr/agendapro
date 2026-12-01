import type { FastifyInstance } from 'fastify';
import { Prisma } from '@prisma/client';
import { z } from 'zod';
import { prisma } from '../lib/prisma';
import { conflict, notFound } from '../lib/errors';
import { doc, idParams } from '../lib/docs';
import { onlyDigits } from '../lib/time';
import { optionalText, phoneSchema } from '../lib/validators';
import { requireProfessional } from '../plugins/auth';
import { revenue } from '../services/scheduling';

const clientBody = z.object({
  name: z.string().trim().min(2, 'Informe o nome do cliente').max(80),
  phone: phoneSchema,
  notes: optionalText(500),
});

const listQuery = z.object({ search: z.string().trim().optional() });

function isUniqueViolation(e: unknown) {
  return e instanceof Prisma.PrismaClientKnownRequestError && e.code === 'P2002';
}

export async function clientRoutes(app: FastifyInstance) {
  app.addHook('onRequest', requireProfessional);

  async function findOwn(id: string, professionalId: string) {
    const client = await prisma.client.findFirst({ where: { id, professionalId } });
    if (!client) throw notFound('Cliente não encontrado');
    return client;
  }

  app.get(
    '/clients',
    doc({ tag: 'Profissional', summary: 'Lista os clientes com busca por nome ou telefone', querystring: listQuery }),
    async (request) => {
      const { search } = listQuery.parse(request.query);
      const digits = search ? onlyDigits(search) : '';
      const clients = await prisma.client.findMany({
        where: {
          professionalId: request.user.sub,
          ...(search
            ? {
                OR: [
                  { name: { contains: search, mode: 'insensitive' } },
                  ...(digits ? [{ phone: { contains: digits } }] : []),
                ],
              }
            : {}),
        },
        orderBy: { name: 'asc' },
        include: {
          appointments: {
            // Última visita: o atendimento mais recente que já aconteceu.
            where: { status: { not: 'CANCELADO' }, startsAt: { lte: new Date() } },
            orderBy: { startsAt: 'desc' },
            take: 1,
            select: { startsAt: true },
          },
        },
      });
      return clients.map((c) => ({
        id: c.id,
        name: c.name,
        phone: c.phone,
        notes: c.notes,
        hasAccount: c.userId !== null,
        lastAppointmentAt: c.appointments[0]?.startsAt.toISOString() ?? null,
      }));
    },
  );

  app.post(
    '/clients',
    doc({ tag: 'Profissional', summary: 'Cria um cliente', body: clientBody }),
    async (request, reply) => {
      const body = clientBody.parse(request.body);
      // Se já existir um usuário cliente com esse telefone, liga o histórico (regra 11).
      const linkedUser = await prisma.user.findFirst({ where: { role: 'CLIENT', phone: body.phone } });
      try {
        const client = await prisma.client.create({
          data: {
            professionalId: request.user.sub,
            name: body.name,
            phone: body.phone,
            notes: body.notes ?? null,
            userId: linkedUser?.id ?? null,
          },
        });
        return reply.status(201).send({ ...client, hasAccount: client.userId !== null, createdAt: client.createdAt.toISOString() });
      } catch (e) {
        if (isUniqueViolation(e)) throw conflict('Já existe um cliente com esse telefone');
        throw e;
      }
    },
  );

  app.get(
    '/clients/:id',
    doc({
      tag: 'Profissional',
      summary: 'Detalhe do cliente com histórico, total gasto e nº de faltas',
      params: idParams,
    }),
    async (request) => {
      const { id } = idParams.parse(request.params);
      await findOwn(id, request.user.sub);
      const client = await prisma.client.findUniqueOrThrow({
        where: { id },
        include: {
          appointments: {
            orderBy: { startsAt: 'desc' },
            include: { service: { select: { id: true, name: true, durationMinutes: true } } },
          },
        },
      });
      const appts = client.appointments;
      return {
        id: client.id,
        name: client.name,
        phone: client.phone,
        notes: client.notes,
        hasAccount: client.userId !== null,
        createdAt: client.createdAt.toISOString(),
        stats: {
          totalAppointments: appts.filter((a) => a.status !== 'CANCELADO').length,
          totalSpent: revenue(appts),
          noShows: appts.filter((a) => a.status === 'FALTOU').length,
        },
        history: appts.map((a) => ({
          id: a.id,
          startsAt: a.startsAt.toISOString(),
          endsAt: a.endsAt.toISOString(),
          price: Number(a.price),
          status: a.status,
          source: a.source,
          service: a.service,
        })),
      };
    },
  );

  app.put(
    '/clients/:id',
    doc({ tag: 'Profissional', summary: 'Edita um cliente', params: idParams, body: clientBody.partial() }),
    async (request) => {
      const { id } = idParams.parse(request.params);
      const body = clientBody.partial().parse(request.body);
      await findOwn(id, request.user.sub);
      try {
        const client = await prisma.client.update({ where: { id }, data: body });
        return { ...client, hasAccount: client.userId !== null, createdAt: client.createdAt.toISOString() };
      } catch (e) {
        if (isUniqueViolation(e)) throw conflict('Já existe um cliente com esse telefone');
        throw e;
      }
    },
  );

  app.delete(
    '/clients/:id',
    doc({ tag: 'Profissional', summary: 'Remove um cliente e os atendimentos dele', params: idParams }),
    async (request, reply) => {
      const { id } = idParams.parse(request.params);
      await findOwn(id, request.user.sub);
      await prisma.$transaction([
        prisma.appointment.deleteMany({ where: { clientId: id } }),
        prisma.client.delete({ where: { id } }),
      ]);
      return reply.status(204).send();
    },
  );
}
