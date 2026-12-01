import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { prisma } from '../lib/prisma';
import { conflict, notFound } from '../lib/errors';
import { doc } from '../lib/docs';
import { optionalText, phoneSchema } from '../lib/validators';
import { serializeUser } from '../lib/users';
import { authenticate } from '../plugins/auth';

const updateMeBody = z.object({
  name: z.string().trim().min(2, 'Informe o nome').optional(),
  email: z.string().trim().toLowerCase().email('E-mail inválido').optional(),
  phone: phoneSchema.optional(),
  // Só para profissional
  businessName: z.string().trim().min(2, 'Informe o nome do negócio').max(80).optional(),
  profession: z.string().trim().min(2, 'Informe a profissão').max(80).optional(),
  address: optionalText(200),
  about: optionalText(500),
  listed: z.boolean().optional(),
});

export async function meRoutes(app: FastifyInstance) {
  app.get(
    '/me',
    { ...doc({ tag: 'Perfil', summary: 'Perfil do usuário logado' }), onRequest: authenticate },
    async (request) => {
      const user = await prisma.user.findUnique({ where: { id: request.user.sub } });
      if (!user) throw notFound('Usuário não encontrado');
      return serializeUser(user);
    },
  );

  app.put(
    '/me',
    {
      ...doc({
        tag: 'Perfil',
        summary: 'Atualiza o perfil (profissional também edita os dados do negócio)',
        body: updateMeBody,
      }),
      onRequest: authenticate,
    },
    async (request) => {
      const body = updateMeBody.parse(request.body);
      const isPro = request.user.role === 'PROFESSIONAL';
      if (body.email) {
        const other = await prisma.user.findUnique({ where: { email: body.email } });
        if (other && other.id !== request.user.sub) throw conflict('Este e-mail já está em uso');
      }
      const { businessName, profession, address, about, listed, ...common } = body;
      const user = await prisma.user.update({
        where: { id: request.user.sub },
        data: { ...common, ...(isPro ? { businessName, profession, address, about, listed } : {}) },
      });
      return serializeUser(user);
    },
  );
}
