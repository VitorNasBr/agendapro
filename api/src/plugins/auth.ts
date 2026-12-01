import type { FastifyReply, FastifyRequest } from 'fastify';
import { AppError, forbidden } from '../lib/errors';

export type Role = 'PROFESSIONAL' | 'CLIENT';

declare module '@fastify/jwt' {
  interface FastifyJWT {
    payload: { sub: string; role: Role };
    user: { sub: string; role: Role };
  }
}

export async function authenticate(request: FastifyRequest) {
  try {
    await request.jwtVerify();
  } catch {
    throw new AppError(401, 'Sessão expirada ou inválida, faça login novamente');
  }
}

export async function requireProfessional(request: FastifyRequest, _reply: FastifyReply) {
  await authenticate(request);
  if (request.user.role !== 'PROFESSIONAL') throw forbidden('Acesso permitido apenas para profissionais');
}

export async function requireClient(request: FastifyRequest, _reply: FastifyReply) {
  await authenticate(request);
  if (request.user.role !== 'CLIENT') throw forbidden('Acesso permitido apenas para clientes');
}
