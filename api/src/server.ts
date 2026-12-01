import 'dotenv/config';
import { buildApp } from './app';

const port = Number(process.env.PORT ?? 3333);

const app = await buildApp({ logger: true });
await app.listen({ port, host: '0.0.0.0' });
app.log.info(`Swagger em http://localhost:${port}/docs`);
