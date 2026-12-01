import type { FastifyInstance } from 'fastify';
import { DateTime } from 'luxon';
import { z } from 'zod';
import { prisma } from '../lib/prisma';
import { badRequest } from '../lib/errors';
import { doc } from '../lib/docs';
import { TZ } from '../lib/time';
import { requireProfessional } from '../plugins/auth';
import { buildMonthSummary } from '../services/dashboard';

const summaryQuery = z.object({
  month: z
    .string()
    .regex(/^\d{4}-\d{2}$/, 'Mês inválido, use AAAA-MM')
    .optional()
    .describe('AAAA-MM (padrão: mês atual)'),
});

export async function dashboardRoutes(app: FastifyInstance) {
  app.addHook('onRequest', requireProfessional);

  app.get(
    '/dashboard/summary',
    doc({
      tag: 'Profissional',
      summary: 'Resumo de hoje e do mês',
      description:
        'Concluídos, cancelados, faltas, taxa de faltas, faturamento (só concluídos), atendimentos por semana e serviços mais feitos.',
      querystring: summaryQuery,
    }),
    async (request) => {
      const q = summaryQuery.parse(request.query);
      const professionalId = request.user.sub;
      const now = DateTime.now().setZone(TZ);
      const monthStart = q.month ? DateTime.fromFormat(q.month, 'yyyy-MM', { zone: TZ }) : now.startOf('month');
      if (!monthStart.isValid) throw badRequest('Mês inválido, use AAAA-MM');
      const monthEnd = monthStart.plus({ months: 1 });
      const todayStart = now.startOf('day');

      const include = {
        client: { select: { name: true } },
        service: { select: { name: true } },
      };
      const [monthAppts, todayAppts] = await Promise.all([
        prisma.appointment.findMany({
          where: { professionalId, startsAt: { gte: monthStart.toJSDate(), lt: monthEnd.toJSDate() } },
          include,
        }),
        prisma.appointment.findMany({
          where: {
            professionalId,
            startsAt: { gte: todayStart.toJSDate(), lt: todayStart.plus({ days: 1 }).toJSDate() },
          },
          orderBy: { startsAt: 'asc' },
          include,
        }),
      ]);

      const activeToday = todayAppts.filter((a) => a.status !== 'CANCELADO');
      const next = activeToday.find((a) => a.status === 'AGENDADO' && a.startsAt.getTime() >= now.toMillis());

      return {
        month: monthStart.toFormat('yyyy-MM'),
        today: {
          count: activeToday.length,
          next: next ? { startsAt: next.startsAt.toISOString(), clientName: next.client.name, serviceName: next.service.name } : null,
        },
        ...buildMonthSummary(
          monthStart,
          monthAppts.map((a) => ({ startsAt: a.startsAt, status: a.status, price: a.price, serviceName: a.service.name })),
        ),
      };
    },
  );
}
