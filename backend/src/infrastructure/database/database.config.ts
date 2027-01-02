import { readFileSync } from 'node:fs';

export function runtimeDatabase(env: NodeJS.ProcessEnv) {
  const user = env.MOMENT_DB_USER ?? 'moment_app';
  const database = env.MOMENT_DB_NAME ?? 'moment';
  const host = env.MOMENT_DB_HOST ?? '127.0.0.1';
  const port = env.MOMENT_DB_PORT ?? '5432';
  const allowedDatabase =
    database === 'moment' ||
    (env.NODE_ENV === 'test' && database === 'moment_test');

  if (
    user !== 'moment_app' ||
    !allowedDatabase ||
    !['localhost', '127.0.0.1', 'postgres'].includes(host) ||
    !/^[1-9]\d{0,4}$/.test(port) ||
    Number(port) > 65535
  ) {
    throw new Error('Invalid Moment runtime database settings');
  }

  const file = env.MOMENT_DB_PASSWORD_FILE;
  const direct = env.MOMENT_DB_PASSWORD;
  if (file && direct !== undefined) {
    throw new Error('Configure only one runtime password source');
  }
  const password = file ? readFileSync(file, 'utf8').trim() : direct;
  if (!password?.trim()) {
    throw new Error('Missing Moment runtime database password');
  }

  return {
    host,
    port: Number(port),
    database,
    user,
    password,
    max: 5,
    connectionTimeoutMillis: 5000,
    idleTimeoutMillis: 10000,
    application_name: 'moment-api',
  };
}
