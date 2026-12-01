/**
 * Regras de negócio de agendamento (funções puras, sem banco).
 */
import { DateTime } from 'luxon';
import { AppError } from '../lib/errors';
import { TZ, timeToMinutes, toLocal, weekdayOf } from '../lib/time';

export type Status = 'AGENDADO' | 'CONCLUIDO' | 'CANCELADO' | 'FALTOU';

export interface WorkingHourLike {
  weekday: number;
  startTime: string | null;
  endTime: string | null;
}

export interface Interval {
  startsAt: Date;
  endsAt: Date;
}

/** Status que ocupam a agenda (regra 3). */
export const BLOCKING_STATUSES: Status[] = ['AGENDADO', 'CONCLUIDO'];

export const SLOT_STEP_MINUTES = 15;
export const CLIENT_CANCEL_MIN_HOURS = 2;

/** Intervalos semiabertos [início, fim): 10:00–10:30 e 10:30–11:00 não conflitam. */
export function overlaps(a: Interval, b: Interval): boolean {
  return a.startsAt.getTime() < b.endsAt.getTime() && b.startsAt.getTime() < a.endsAt.getTime();
}

export function hasConflict(candidate: Interval, existing: Interval[]): boolean {
  return existing.some((e) => overlaps(candidate, e));
}

export function computeEndsAt(startsAt: Date, durationMinutes: number): Date {
  return new Date(startsAt.getTime() + durationMinutes * 60_000);
}

/** Verifica se o intervalo cabe no horário de trabalho do dia da semana (em São Paulo). */
export function isWithinWorkingHours(interval: Interval, workingHours: WorkingHourLike[]): boolean {
  const wh = workingHours.find((w) => w.weekday === weekdayOf(interval.startsAt));
  if (!wh || !wh.startTime || !wh.endTime) return false;

  const start = toLocal(interval.startsAt);
  const end = toLocal(interval.endsAt);
  const dayStart = start.startOf('day');
  const startMin = start.diff(dayStart, 'minutes').minutes;
  const endMin = end.diff(dayStart, 'minutes').minutes;

  return startMin >= timeToMinutes(wh.startTime) && endMin <= timeToMinutes(wh.endTime);
}

export function isInPast(startsAt: Date, now: Date): boolean {
  return startsAt.getTime() < now.getTime();
}

/**
 * Valida um novo atendimento (ou remarcação). Lança AppError:
 * 422 no passado / fora do horário de trabalho, 409 em conflito.
 */
export function validateSlot(params: {
  interval: Interval;
  now: Date;
  workingHours: WorkingHourLike[];
  existing: Interval[];
}): void {
  const { interval, now, workingHours, existing } = params;
  if (isInPast(interval.startsAt, now)) {
    throw new AppError(422, 'Não é possível agendar no passado');
  }
  if (!isWithinWorkingHours(interval, workingHours)) {
    throw new AppError(422, 'Horário fora do expediente do profissional');
  }
  if (hasConflict(interval, existing)) {
    throw new AppError(409, 'Esse horário acabou de ser ocupado, escolha outro');
  }
}

/** Horários livres de 15 em 15 min (regra 9). `date` no formato YYYY-MM-DD. */
export function availableSlots(params: {
  date: string;
  durationMinutes: number;
  workingHours: WorkingHourLike[];
  existing: Interval[];
  now: Date;
}): Date[] {
  const { date, durationMinutes, workingHours, existing, now } = params;
  const day = DateTime.fromISO(date, { zone: TZ }).startOf('day');
  if (!day.isValid) return [];

  const wh = workingHours.find((w) => w.weekday === day.weekday % 7);
  if (!wh || !wh.startTime || !wh.endTime) return [];

  const open = timeToMinutes(wh.startTime);
  const close = timeToMinutes(wh.endTime);
  const slots: Date[] = [];

  for (let m = open; m + durationMinutes <= close; m += SLOT_STEP_MINUTES) {
    const startsAt = day.plus({ minutes: m }).toJSDate();
    const interval = { startsAt, endsAt: computeEndsAt(startsAt, durationMinutes) };
    if (isInPast(startsAt, now)) continue;
    if (hasConflict(interval, existing)) continue;
    slots.push(startsAt);
  }
  return slots;
}

/** Transições permitidas: AGENDADO → CONCLUIDO | CANCELADO | FALTOU (regra 6). */
export function canTransition(from: Status, to: Status): boolean {
  return from === 'AGENDADO' && (to === 'CONCLUIDO' || to === 'CANCELADO' || to === 'FALTOU');
}

/** Cliente só cancela com mais de 2 horas de antecedência. */
export function canClientCancel(startsAt: Date, now: Date): boolean {
  return startsAt.getTime() - now.getTime() > CLIENT_CANCEL_MIN_HOURS * 3_600_000;
}

/** Faturamento = soma dos preços dos atendimentos CONCLUIDO (regra 8). */
export function revenue(appointments: { status: Status; price: unknown }[]): number {
  const cents = appointments
    .filter((a) => a.status === 'CONCLUIDO')
    .reduce((sum, a) => sum + Math.round(Number(a.price) * 100), 0);
  return cents / 100;
}

/** Taxa de faltas em % (faltas / (concluídos + faltas)), arredondada para inteiro. */
export function noShowRate(completed: number, noShows: number): number {
  const total = completed + noShows;
  return total === 0 ? 0 : Math.round((noShows / total) * 100);
}
