import type { FastifyInstance } from 'fastify';
import type { Service } from '@prisma/client';
import { z } from 'zod';
import { prisma } from '../lib/prisma';
import { notFound } from '../lib/errors';
import { doc, idParams } from '../lib/docs';
import { requireProfessional } from '../plugins/auth';

const serviceBody = z.object({
  name: z.string().trim().min(2, 'Informe o nome do serviço').max(80),
  durationMinutes: z.number().int().min(5, 'Duração mínima de 5 minutos').max(600, 'Duração máxima de 10 horas'),
  price: z.number().min(0, 'O preço não pode ser negativo').max(100000),
  active: z.boolean().optional(),
});

export function serializeService(s: Service) {
  return {
    id: s.id,
    name: s.name,
    durationMinutes: s.durationMinutes,
    price: Number(s.price),
    active: s.active,
  };
}

export async function serviceRoutes(app: FastifyInstance) {
  app.addHook('onRequest', requireProfessional);

  async function findOwn(id: string, userId: string) {
    const service = await prisma.service.findFirst({ where: { id, userId } });
    if (!service) throw notFound('Serviço não encontrado');
    return service;
  }

  app.get('/services', doc({ tag: 'Profissional', summary: 'Lista os serviços (ativos e inativos)' }), async (request) => {
    const services = await prisma.service.findMany({
      where: { userId: request.user.sub },
      orderBy: [{ active: 'desc' }, { name: 'asc' }],
    });
    return services.map(serializeService);
  });

  app.post(
    '/services',
    doc({ tag: 'Profissional', summary: 'Cria um serviço', body: serviceBody }),
    async (request, reply) => {
      const body = serviceBody.parse(request.body);
      const service = await prisma.service.create({ data: { ...body, userId: request.user.sub } });
      return reply.status(201).send(serializeService(service));
    },
  );

  app.put(
    '/services/:id',
    doc({ tag: 'Profissional', summary: 'Edita um serviço', params: idParams, body: serviceBody.partial() }),
    async (request) => {
      const { id } = idParams.parse(request.params);
      const body = serviceBody.partial().parse(request.body);
      await findOwn(id, request.user.sub);
      const service = await prisma.service.update({ where: { id }, data: body });
      return serializeService(service);
    },
  );

  app.delete(
    '/services/:id',
    doc({
      tag: 'Profissional',
      summary: 'Desativa um serviço',
      description: 'O serviço não é apagado (mantém o histórico), só deixa de aparecer para os clientes.',
      params: idParams,
    }),
    async (request) => {
      const { id } = idParams.parse(request.params);
      await findOwn(id, request.user.sub);
      const service = await prisma.service.update({ where: { id }, data: { active: false } });
      return serializeService(service);
    },
  );
}
