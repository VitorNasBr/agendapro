import { DateTime } from 'luxon';

/** Fuso de referência para horário de trabalho e horários livres. */
export const TZ = 'America/Sao_Paulo';

export function toLocal(date: Date): DateTime {
  return DateTime.fromJSDate(date, { zone: TZ });
}

/** 0 = domingo ... 6 = sábado (mesma convenção do modelo WorkingHour). */
export function weekdayOf(date: Date): number {
  return toLocal(date).weekday % 7;
}

/** "09:30" -> 570 */
export function timeToMinutes(time: string): number {
  const [h, m] = time.split(':').map(Number);
  return h * 60 + m;
}

export function isValidTime(time: string): boolean {
  return /^([01]\d|2[0-3]):[0-5]\d$/.test(time);
}

/** Início do dia (00:00 em São Paulo) de uma data "YYYY-MM-DD". */
export function startOfLocalDay(date: string): DateTime {
  return DateTime.fromISO(date, { zone: TZ }).startOf('day');
}

export function money(value: unknown): number {
  return Number(value);
}

export function onlyDigits(value: string): string {
  return value.replace(/\D/g, '');
}
