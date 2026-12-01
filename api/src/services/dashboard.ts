import { DateTime } from 'luxon';
import { TZ } from '../lib/time';
import { Status, noShowRate, revenue } from './scheduling';

export interface DashboardAppointment {
  startsAt: Date;
  status: Status;
  price: unknown;
  serviceName: string;
}

/**
 * Indicadores de um mês. As semanas são faixas de dias do mês
 * (1–7, 8–14, 15–21, 22–28, 29–fim) e contam atendimentos não cancelados.
 */
export function buildMonthSummary(monthStart: DateTime, appointments: DashboardAppointment[]) {
  const completed = appointments.filter((a) => a.status === 'CONCLUIDO').length;
  const cancelled = appointments.filter((a) => a.status === 'CANCELADO').length;
  const noShows = appointments.filter((a) => a.status === 'FALTOU').length;
  const scheduled = appointments.filter((a) => a.status === 'AGENDADO').length;
  const active = appointments.filter((a) => a.status !== 'CANCELADO');

  const weekCount = Math.ceil(monthStart.daysInMonth! / 7);
  const weeks = Array.from({ length: weekCount }, (_, i) => ({ label: `Sem ${i + 1}`, count: 0 }));
  for (const a of active) {
    const day = DateTime.fromJSDate(a.startsAt, { zone: TZ }).day;
    weeks[Math.min(Math.floor((day - 1) / 7), weekCount - 1)].count++;
  }

  const byService = new Map<string, number>();
  for (const a of active) byService.set(a.serviceName, (byService.get(a.serviceName) ?? 0) + 1);
  const topServices = [...byService.entries()]
    .map(([name, count]) => ({ name, count }))
    .sort((a, b) => b.count - a.count || a.name.localeCompare(b.name))
    .slice(0, 5);

  return {
    totals: {
      total: appointments.length,
      scheduled,
      completed,
      cancelled,
      noShows,
      noShowRate: noShowRate(completed, noShows),
      revenue: revenue(appointments),
    },
    weeks,
    topServices,
  };
}
