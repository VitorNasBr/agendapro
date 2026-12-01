import { describe, expect, it } from 'vitest';
import { DateTime } from 'luxon';
import { AppError } from '../src/lib/errors';
import {
  availableSlots,
  canClientCancel,
  canTransition,
  hasConflict,
  isWithinWorkingHours,
  overlaps,
  revenue,
  validateSlot,
  WorkingHourLike,
} from '../src/services/scheduling';
import { buildMonthSummary } from '../src/services/dashboard';

// 2026-12-01 é terça-feira. São Paulo = UTC-3.
const at = (local: string) => DateTime.fromISO(local, { zone: 'America/Sao_Paulo' }).toJSDate();
const iv = (start: string, end: string) => ({ startsAt: at(start), endsAt: at(end) });

const workingHours: WorkingHourLike[] = [
  { weekday: 0, startTime: null, endTime: null },
  { weekday: 1, startTime: '09:00', endTime: '18:00' },
  { weekday: 2, startTime: '09:00', endTime: '12:00' },
  { weekday: 3, startTime: '09:00', endTime: '18:00' },
  { weekday: 4, startTime: '09:00', endTime: '18:00' },
  { weekday: 5, startTime: '09:00', endTime: '18:00' },
  { weekday: 6, startTime: '09:00', endTime: '13:00' },
];

const earlyNow = at('2026-11-30T08:00');

function expectAppError(fn: () => void, status: number) {
  try {
    fn();
  } catch (e) {
    expect(e).toBeInstanceOf(AppError);
    expect((e as AppError).statusCode).toBe(status);
    return;
  }
  throw new Error('esperava um erro');
}

describe('conflito de horário', () => {
  const base = iv('2026-12-01T10:00', '2026-12-01T10:30');

  it('detecta sobreposição parcial', () => {
    expect(overlaps(base, iv('2026-12-01T10:15', '2026-12-01T10:45'))).toBe(true);
    expect(overlaps(base, iv('2026-12-01T09:45', '2026-12-01T10:15'))).toBe(true);
  });

  it('detecta sobreposição total (igual, contido e contendo)', () => {
    expect(overlaps(base, iv('2026-12-01T10:00', '2026-12-01T10:30'))).toBe(true);
    expect(overlaps(base, iv('2026-12-01T10:10', '2026-12-01T10:20'))).toBe(true);
    expect(overlaps(base, iv('2026-12-01T09:00', '2026-12-01T11:00'))).toBe(true);
  });

  it('horários encostados não conflitam (10:00–10:30 e 10:30–11:00)', () => {
    expect(overlaps(base, iv('2026-12-01T10:30', '2026-12-01T11:00'))).toBe(false);
    expect(overlaps(base, iv('2026-12-01T09:30', '2026-12-01T10:00'))).toBe(false);
  });

  it('hasConflict verifica contra a lista', () => {
    expect(hasConflict(base, [iv('2026-12-01T11:00', '2026-12-01T11:30')])).toBe(false);
    expect(hasConflict(base, [iv('2026-12-01T11:00', '2026-12-01T11:30'), base])).toBe(true);
  });
});

describe('horário de trabalho', () => {
  it('aceita dentro do expediente, inclusive terminando no fechamento', () => {
    expect(isWithinWorkingHours(iv('2026-12-01T09:00', '2026-12-01T09:30'), workingHours)).toBe(true);
    expect(isWithinWorkingHours(iv('2026-12-01T11:30', '2026-12-01T12:00'), workingHours)).toBe(true);
  });

  it('recusa antes da abertura ou depois do fechamento', () => {
    expect(isWithinWorkingHours(iv('2026-12-01T08:45', '2026-12-01T09:15'), workingHours)).toBe(false);
    expect(isWithinWorkingHours(iv('2026-12-01T11:45', '2026-12-01T12:15'), workingHours)).toBe(false);
  });

  it('recusa dia fechado (domingo)', () => {
    expect(isWithinWorkingHours(iv('2026-12-06T10:00', '2026-12-06T10:30'), workingHours)).toBe(false);
  });

  it('validateSlot: fora do expediente e dia fechado → 422', () => {
    expectAppError(
      () => validateSlot({ interval: iv('2026-12-01T13:00', '2026-12-01T13:30'), now: earlyNow, workingHours, existing: [] }),
      422,
    );
    expectAppError(
      () => validateSlot({ interval: iv('2026-12-06T10:00', '2026-12-06T10:30'), now: earlyNow, workingHours, existing: [] }),
      422,
    );
  });
});

describe('agendamento no passado', () => {
  it('validateSlot: passado → 422', () => {
    expectAppError(
      () =>
        validateSlot({
          interval: iv('2026-12-01T09:00', '2026-12-01T09:30'),
          now: at('2026-12-01T10:00'),
          workingHours,
          existing: [],
        }),
      422,
    );
  });

  it('validateSlot: conflito → 409 e horário válido passa', () => {
    const existing = [iv('2026-12-01T10:00', '2026-12-01T10:30')];
    expectAppError(
      () => validateSlot({ interval: iv('2026-12-01T10:15', '2026-12-01T10:45'), now: earlyNow, workingHours, existing }),
      409,
    );
    expect(() =>
      validateSlot({ interval: iv('2026-12-01T10:30', '2026-12-01T11:00'), now: earlyNow, workingHours, existing }),
    ).not.toThrow();
  });
});

describe('transições de status', () => {
  it('AGENDADO pode ir para CONCLUIDO, CANCELADO e FALTOU', () => {
    expect(canTransition('AGENDADO', 'CONCLUIDO')).toBe(true);
    expect(canTransition('AGENDADO', 'CANCELADO')).toBe(true);
    expect(canTransition('AGENDADO', 'FALTOU')).toBe(true);
  });

  it('status finais não mudam e AGENDADO não volta para AGENDADO', () => {
    expect(canTransition('CONCLUIDO', 'CANCELADO')).toBe(false);
    expect(canTransition('CANCELADO', 'CONCLUIDO')).toBe(false);
    expect(canTransition('FALTOU', 'CONCLUIDO')).toBe(false);
    expect(canTransition('AGENDADO', 'AGENDADO')).toBe(false);
  });
});

describe('horários livres', () => {
  it('gera de 15 em 15 min onde cabe o serviço e pula os conflitos', () => {
    const slots = availableSlots({
      date: '2026-12-01',
      durationMinutes: 30,
      workingHours,
      existing: [iv('2026-12-01T10:00', '2026-12-01T10:30')],
      now: earlyNow,
    });
    const times = slots.map((d) => DateTime.fromJSDate(d, { zone: 'America/Sao_Paulo' }).toFormat('HH:mm'));
    expect(times).toEqual(['09:00', '09:15', '09:30', '10:30', '10:45', '11:00', '11:15', '11:30']);
  });

  it('não oferece horários que já passaram', () => {
    const slots = availableSlots({
      date: '2026-12-01',
      durationMinutes: 30,
      workingHours,
      existing: [],
      now: at('2026-12-01T11:00'),
    });
    expect(slots.map((d) => d.toISOString())).toEqual([at('2026-12-01T11:00'), at('2026-12-01T11:15'), at('2026-12-01T11:30')].map((d) => d.toISOString()));
  });

  it('dia fechado não tem horários', () => {
    expect(availableSlots({ date: '2026-12-06', durationMinutes: 30, workingHours, existing: [], now: earlyNow })).toEqual([]);
  });

  it('serviço maior que o expediente não tem horários', () => {
    expect(availableSlots({ date: '2026-12-01', durationMinutes: 240, workingHours, existing: [], now: earlyNow })).toEqual([]);
  });
});

describe('cancelamento pelo cliente', () => {
  const start = at('2026-12-01T15:00');
  it('permite com mais de 2 horas', () => {
    expect(canClientCancel(start, at('2026-12-01T12:59'))).toBe(true);
  });
  it('recusa com 2 horas ou menos', () => {
    expect(canClientCancel(start, at('2026-12-01T13:00'))).toBe(false);
    expect(canClientCancel(start, at('2026-12-01T14:30'))).toBe(false);
  });
});

describe('faturamento', () => {
  it('soma só atendimentos concluídos', () => {
    expect(
      revenue([
        { status: 'CONCLUIDO', price: 35 },
        { status: 'CONCLUIDO', price: '55.50' },
        { status: 'AGENDADO', price: 100 },
        { status: 'CANCELADO', price: 100 },
        { status: 'FALTOU', price: 100 },
      ]),
    ).toBe(90.5);
  });

  it('resumo do mês: contadores, taxa de faltas e semanas', () => {
    const month = DateTime.fromISO('2026-12-01', { zone: 'America/Sao_Paulo' });
    const s = buildMonthSummary(month, [
      { startsAt: at('2026-12-01T10:00'), status: 'CONCLUIDO', price: 35, serviceName: 'Corte' },
      { startsAt: at('2026-12-02T10:00'), status: 'CONCLUIDO', price: 55, serviceName: 'Corte + barba' },
      { startsAt: at('2026-12-09T10:00'), status: 'FALTOU', price: 35, serviceName: 'Corte' },
      { startsAt: at('2026-12-10T10:00'), status: 'CANCELADO', price: 35, serviceName: 'Corte' },
      { startsAt: at('2026-12-31T10:00'), status: 'AGENDADO', price: 25, serviceName: 'Barba' },
    ]);
    expect(s.totals).toMatchObject({ completed: 2, cancelled: 1, noShows: 1, scheduled: 1, revenue: 90, noShowRate: 33 });
    expect(s.weeks.map((w) => w.count)).toEqual([2, 1, 0, 0, 1]);
    expect(s.topServices[0]).toEqual({ name: 'Corte', count: 2 });
  });
});
