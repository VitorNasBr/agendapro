import Fastify, { FastifyError } from 'fastify';
import cors from '@fastify/cors';
import jwt from '@fastify/jwt';
import swagger from '@fastify/swagger';
import swaggerUi from '@fastify/swagger-ui';
import { z, ZodError } from 'zod';
import { AppError } from './lib/errors';
import { authRoutes } from './routes/auth';
import { meRoutes } from './routes/me';
import { workingHoursRoutes } from './routes/working-hours';
import { serviceRoutes } from './routes/services';
import { clientRoutes } from './routes/clients';
import { appointmentRoutes } from './routes/appointments';
import { dashboardRoutes } from './routes/dashboard';
import { publicRoutes } from './routes/public';
import { bookingRoutes } from './routes/bookings';

z.config(z.locales.pt());

export async function buildApp(opts: { logger?: boolean } = {}) {
  const app = Fastify({ logger: opts.logger ?? false });

  // Os schemas das rotas servem só para o Swagger; a validação é feita com zod.
  app.setValidatorCompiler(() => () => true);

  await app.register(cors, { origin: true, methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'] });
  await app.register(jwt, {
    secret: process.env.JWT_SECRET ?? 'dev-secret',
    sign: { expiresIn: '7d' },
  });

  await app.register(swagger, {
    openapi: {
      info: { title: 'AgendaPro API', description: 'API do app AgendaPro', version: '1.0.0' },
      components: { securitySchemes: { bearerAuth: { type: 'http', scheme: 'bearer', bearerFormat: 'JWT' } } },
    },
  });
  await app.register(swaggerUi, { routePrefix: '/docs' });

  app.setErrorHandler((error: FastifyError | Error, request, reply) => {
    if (error instanceof AppError) {
      return reply.status(error.statusCode).send({ message: error.message });
    }
    if (error instanceof ZodError) {
      const issue = error.issues[0];
      const field = issue?.path.join('.');
      return reply.status(400).send({ message: field ? `${field}: ${issue.message}` : (issue?.message ?? 'Dados inválidos') });
    }
    const status = (error as FastifyError).statusCode;
    if (status === 401) return reply.status(401).send({ message: 'Sessão expirada ou inválida, faça login novamente' });
    if (status && status >= 400 && status < 500) {
      return reply.status(status).send({ message: 'Requisição inválida' });
    }
    request.log.error(error);
    return reply.status(500).send({ message: 'Erro interno do servidor' });
  });

  app.setNotFoundHandler((_request, reply) => reply.status(404).send({ message: 'Rota não encontrada' }));

  app.get('/health', { schema: { hide: true } }, async () => ({ status: 'ok' }));

  await app.register(authRoutes);
  await app.register(meRoutes);
  await app.register(workingHoursRoutes);
  await app.register(serviceRoutes);
  await app.register(clientRoutes);
  await app.register(appointmentRoutes);
  await app.register(dashboardRoutes);
  await app.register(publicRoutes);
  await app.register(bookingRoutes);

  return app;
}
