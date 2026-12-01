import { z } from 'zod';

type Tag = 'Auth' | 'Perfil' | 'Profissional' | 'Cliente' | 'Público';

function toJson(schema: z.ZodType) {
  const json = z.toJSONSchema(schema, { target: 'draft-7', io: 'input', unrepresentable: 'any' }) as Record<string, unknown>;
  delete json.$schema;
  return json;
}

/**
 * Monta a documentação Swagger de uma rota a partir dos schemas zod.
 * A validação de verdade é feita com zod dentro do handler.
 */
export function doc(opts: {
  tag: Tag;
  summary: string;
  description?: string;
  body?: z.ZodType;
  querystring?: z.ZodType;
  params?: z.ZodType;
  auth?: boolean;
}) {
  return {
    schema: {
      tags: [opts.tag],
      summary: opts.summary,
      ...(opts.description ? { description: opts.description } : {}),
      ...(opts.body ? { body: toJson(opts.body) } : {}),
      ...(opts.querystring ? { querystring: toJson(opts.querystring) } : {}),
      ...(opts.params ? { params: toJson(opts.params) } : {}),
      ...(opts.auth === false ? {} : { security: [{ bearerAuth: [] }] }),
    },
  };
}

export const idParams = z.object({ id: z.string().uuid() });
