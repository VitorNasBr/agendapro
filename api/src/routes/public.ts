import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { prisma } from '../lib/prisma';
import { notFound } from '../lib/errors';
import { doc, idParams } from '../lib/docs';
import { dateOnly } from '../lib/validators';
import { requireClient } from '../plugins/auth';
import { findAvailableSlots } from '../services/appointments';
import { serializeService } from './services';

const searchQuery = z.object({
  search: z.string().trim().optional().describe('Nome, negócio, serviço ou bairro'),
  profession: z.string().trim().optional(),
});

const slotsQuery = z.object({ date: dateOnly, serviceId: z.string().uuid('Serviço inválido') });

async function findListed(id: string) {
  const pro = await prisma.user.findFirst({ where: { id, role: 'PROFESSIONAL', listed: true } });
  if (!pro) throw notFound('Profissional não encontrado');
  return pro;
}

export async function publicRoutes(app: FastifyInstance) {
  app.addHook('onRequest', requireClient);

  app.get(
    '/public/professionals',
    doc({ tag: 'Cliente', summary: 'Busca profissionais listados', querystring: searchQuery }),
    async (request) => {
      const { search, profession } = searchQuery.parse(request.query);
      const pros = await prisma.user.findMany({
        where: {
          role: 'PROFESSIONAL',
          listed: true,
          ...(profession ? { profession: { equals: profession, mode: 'insensitive' } } : {}),
          ...(search
            ? {
                OR: [
                  { name: { contains: search, mode: 'insensitive' } },
                  { businessName: { contains: search, mode: 'insensitive' } },
                  { profession: { contains: search, mode: 'insensitive' } },
                  { address: { contains: search, mode: 'insensitive' } },
                  { services: { some: { active: true, name: { contains: search, mode: 'insensitive' } } } },
                ],
              }
            : {}),
        },
        orderBy: [{ businessName: 'asc' }, { name: 'asc' }],
        include: { services: { where: { active: true }, select: { price: true } } },
      });
      return pros.map((p) => ({
        id: p.id,
        name: p.name,
        businessName: p.businessName ?? p.name,
        profession: p.profession,
        address: p.address,
        minPrice: p.services.length ? Math.min(...p.services.map((s) => Number(s.price))) : null,
      }));
    },
  );

  app.get(
    '/public/professionals/:id',
    doc({ tag: 'Cliente', summary: 'Dados do negócio, horário de trabalho e serviços ativos', params: idParams }),
    async (request) => {
      const { id } = idParams.parse(request.params);
      await findListed(id);
      const pro = await prisma.user.findUniqueOrThrow({
        where: { id },
        include: {
          workingHours: { orderBy: { weekday: 'asc' } },
          services: { where: { active: true }, orderBy: { name: 'asc' } },
        },
      });
      return {
        id: pro.id,
        name: pro.name,
        businessName: pro.businessName ?? pro.name,
        profession: pro.profession,
        address: pro.address,
        about: pro.about,
        phone: pro.phone,
        slug: pro.slug,
        workingHours: pro.workingHours.map((w) => ({ weekday: w.weekday, startTime: w.startTime, endTime: w.endTime })),
        services: pro.services.map(serializeService),
      };
    },
  );

  app.get(
    '/public/professionals/:id/available-slots',
    doc({ tag: 'Cliente', summary: 'Horários livres do profissional', params: idParams, querystring: slotsQuery }),
    async (request) => {
      const { id } = idParams.parse(request.params);
      const q = slotsQuery.parse(request.query);
      await findListed(id);
      return findAvailableSlots(id, q.serviceId, q.date);
    },
  );
}
