import type { FastifyInstance } from 'fastify';
import bcrypt from 'bcryptjs';
import { z } from 'zod';
import { prisma } from '../lib/prisma';
import { AppError, conflict } from '../lib/errors';
import { doc } from '../lib/docs';
import { phoneSchema } from '../lib/validators';
import { defaultWorkingHours, serializeUser, slugify } from '../lib/users';

const registerBody = z.object({
  role: z.enum(['PROFESSIONAL', 'CLIENT']),
  name: z.string().trim().min(2, 'Informe o nome completo'),
  email: z.string().trim().toLowerCase().email('E-mail inválido'),
  phone: phoneSchema,
  password: z.string().min(6, 'A senha deve ter pelo menos 6 caracteres'),
  profession: z.string().trim().max(80).optional(),
});

const loginBody = z.object({
  email: z.string().trim().toLowerCase().email('E-mail inválido'),
  password: z.string().min(1, 'Informe a senha'),
});

async function uniqueSlug(base: string) {
  const root = slugify(base);
  let slug = root;
  for (let i = 2; await prisma.user.findUnique({ where: { slug } }); i++) slug = `${root}-${i}`;
  return slug;
}

export async function authRoutes(app: FastifyInstance) {
  app.post(
    '/auth/register',
    doc({ tag: 'Auth', summary: 'Cria uma conta de profissional ou cliente', body: registerBody, auth: false }),
    async (request, reply) => {
      const body = registerBody.parse(request.body);
      if (await prisma.user.findUnique({ where: { email: body.email } })) {
        throw conflict('Este e-mail já está cadastrado');
      }
      const isPro = body.role === 'PROFESSIONAL';
      const user = await prisma.user.create({
        data: {
          role: body.role,
          name: body.name,
          email: body.email,
          phone: body.phone,
          passwordHash: await bcrypt.hash(body.password, 10),
          ...(isPro
            ? {
                profession: body.profession || null,
                businessName: body.name,
                slug: await uniqueSlug(body.name),
                workingHours: { create: defaultWorkingHours() },
              }
            : {}),
        },
      });
      const token = app.jwt.sign({ sub: user.id, role: user.role });
      return reply.status(201).send({ token, user: serializeUser(user) });
    },
  );

  app.post(
    '/auth/login',
    doc({ tag: 'Auth', summary: 'Login: retorna o token JWT e o usuário (com role)', body: loginBody, auth: false }),
    async (request) => {
      const body = loginBody.parse(request.body);
      const user = await prisma.user.findUnique({ where: { email: body.email } });
      if (!user || !(await bcrypt.compare(body.password, user.passwordHash))) {
        throw new AppError(401, 'E-mail ou senha incorretos');
      }
      const token = app.jwt.sign({ sub: user.id, role: user.role });
      return { token, user: serializeUser(user) };
    },
  );
}
