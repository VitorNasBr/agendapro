import { execSync } from 'node:child_process';
import { TEST_DATABASE_URL } from '../vitest.config';

/** Cria/atualiza o banco de teste (agendapro_test); os testes limpam as tabelas. */
export default function setup() {
  execSync('npx prisma db push --skip-generate', {
    env: { ...process.env, DATABASE_URL: TEST_DATABASE_URL },
    stdio: 'ignore',
  });
}
