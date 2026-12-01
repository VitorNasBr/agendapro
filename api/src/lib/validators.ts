import { z } from 'zod';
import { onlyDigits } from './time';

export const phoneSchema = z
  .string()
  .transform(onlyDigits)
  .pipe(z.string().min(10, 'Telefone deve ter DDD e número').max(13, 'Telefone inválido'));

/** Texto opcional: string vazia vira null; ausente continua undefined (não altera). */
export const optionalText = (max = 500) =>
  z
    .string()
    .max(max)
    .nullish()
    .transform((v) => (v === undefined ? undefined : v && v.trim() ? v.trim() : null));

export const isoDateTime = z
  .string()
  .refine((v) => !Number.isNaN(Date.parse(v)), 'Data/hora inválida (use ISO 8601)')
  .transform((v) => new Date(v));

export const dateOnly = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Data inválida, use o formato AAAA-MM-DD');
