export class AppError extends Error {
  constructor(
    public readonly statusCode: number,
    message: string,
  ) {
    super(message);
  }
}

export const badRequest = (msg: string) => new AppError(400, msg);
export const forbidden = (msg = 'Você não tem permissão para acessar este recurso') => new AppError(403, msg);
export const notFound = (msg = 'Registro não encontrado') => new AppError(404, msg);
export const conflict = (msg: string) => new AppError(409, msg);
export const unprocessable = (msg: string) => new AppError(422, msg);
