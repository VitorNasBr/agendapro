import type { FastifyReply, FastifyRequest } from 'fastify';
import { AppError, forbidden } from '../lib/errors';
import { prisma } from '../lib/prisma';

export type Role = 'PROFESSIONAL' | 'CLIENT';

declare module '@fastify/jwt' {
  interface FastifyJWT {
    payload: { sub: string; role: Role };
    user: { sub: string; role: Role };
  }
}

const SESSION_INVALID = 'Sessão expirada ou inválida, faça login novamente';

export async function authenticate(request: FastifyRequest) {
  try {
    await request.jwtVerify();
  } catch {
    throw new AppError(401, SESSION_INVALID);
  }
  // Token válido de um usuário que não existe mais (ex.: banco recriado pelo seed).
  const exists = await prisma.user.findUnique({ where: { id: request.user.sub }, select: { id: true } });
  if (!exists) throw new AppError(401, SESSION_INVALID);
}

export async function requireProfessional(request: FastifyRequest, _reply: FastifyReply) {
  await authenticate(request);
  if (request.user.role !== 'PROFESSIONAL') throw forbidden('Acesso permitido apenas para profissionais');
}

export async function requireClient(request: FastifyRequest, _reply: FastifyReply) {
  await authenticate(request);
  if (request.user.role !== 'CLIENT') throw forbidden('Acesso permitido apenas para clientes');
}
