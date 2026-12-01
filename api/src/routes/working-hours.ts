import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { prisma } from '../lib/prisma';
import { doc } from '../lib/docs';
import { isValidTime, timeToMinutes } from '../lib/time';
import { requireProfessional } from '../plugins/auth';

const daySchema = z
  .object({
    weekday: z.number().int().min(0).max(6),
    startTime: z.string().nullable(),
    endTime: z.string().nullable(),
  })
  .refine((d) => (d.startTime === null) === (d.endTime === null), 'Informe início e fim, ou deixe o dia fechado')
  .refine(
    (d) => d.startTime === null || (isValidTime(d.startTime) && isValidTime(d.endTime!)),
    'Horário inválido, use HH:MM',
  )
  .refine(
    (d) => d.startTime === null || timeToMinutes(d.startTime) < timeToMinutes(d.endTime!),
    'O horário de início deve ser antes do fim',
  );

const putBody = z.object({
  days: z
    .array(daySchema)
    .length(7, 'Envie os 7 dias da semana')
    .refine((days) => new Set(days.map((d) => d.weekday)).size === 7, 'Dias da semana repetidos'),
});

async function listDays(userId: string) {
  const rows = await prisma.workingHour.findMany({ where: { userId }, orderBy: { weekday: 'asc' } });
  return [0, 1, 2, 3, 4, 5, 6].map((weekday) => {
    const r = rows.find((w) => w.weekday === weekday);
    return { weekday, startTime: r?.startTime ?? null, endTime: r?.endTime ?? null };
  });
}

export async function workingHoursRoutes(app: FastifyInstance) {
  app.addHook('onRequest', requireProfessional);

  app.get(
    '/working-hours',
    doc({ tag: 'Profissional', summary: 'Horário de trabalho dos 7 dias (0 = domingo)' }),
    async (request) => listDays(request.user.sub),
  );

  app.put(
    '/working-hours',
    doc({ tag: 'Profissional', summary: 'Atualiza o horário de trabalho dos 7 dias', body: putBody }),
    async (request) => {
      const { days } = putBody.parse(request.body);
      const userId = request.user.sub;
      await prisma.$transaction(
        days.map((d) =>
          prisma.workingHour.upsert({
            where: { userId_weekday: { userId, weekday: d.weekday } },
            create: { userId, ...d },
            update: { startTime: d.startTime, endTime: d.endTime },
          }),
        ),
      );
      return listDays(userId);
    },
  );
}
