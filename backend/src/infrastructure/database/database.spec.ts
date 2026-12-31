import { randomBytes } from 'node:crypto';
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { Test } from '@nestjs/testing';
import { runtimeDatabase } from './database.config';
import { DatabaseModule } from './database.module';
import { PrismaService } from './prisma.service';

describe('Moment database', () => {
  const password = randomBytes(32).toString('hex');

  it('uses a bounded pool and ignores unrelated connection settings', () => {
    const config = runtimeDatabase({
      MOMENT_DB_PASSWORD: password,
      PGUSER: 'moment_admin',
      DATABASE_URL: 'invalid',
    });
    expect(config).toMatchObject({
      user: 'moment_app',
      database: 'moment',
      host: '127.0.0.1',
      port: 5432,
      max: 5,
      connectionTimeoutMillis: 5000,
    });
  });

  it.each([
    { MOMENT_DB_USER: 'moment_admin' },
    { MOMENT_DB_USER: 'moment_migrator' },
    { MOMENT_DB_NAME: 'moment_shadow' },
    { MOMENT_DB_PORT: '0' },
    { MOMENT_DB_PORT: '65536' },
    { MOMENT_DB_HOST: 'untrusted.invalid' },
  ])('rejects unsafe settings %o', (settings) => {
    expect(() =>
      runtimeDatabase({ ...settings, MOMENT_DB_PASSWORD: password }),
    ).toThrow('Invalid Moment runtime database settings');
  });

  it('rejects missing and ambiguous credentials', () => {
    expect(() => runtimeDatabase({})).toThrow('Missing');
    expect(() =>
      runtimeDatabase({
        MOMENT_DB_PASSWORD: password,
        MOMENT_DB_PASSWORD_FILE: 'unreadable',
      }),
    ).toThrow('only one');
  });

  it('reads the mounted application secret in Docker', () => {
    const dir = mkdtempSync(join(tmpdir(), 'moment-db-'));
    try {
      const file = join(dir, 'app_password');
      writeFileSync(file, password + '\n', { mode: 0o600 });
      const config = runtimeDatabase({
        MOMENT_DB_HOST: 'postgres',
        MOMENT_DB_PASSWORD_FILE: file,
      });
      expect(config.host).toBe('postgres');
      expect(config.password === password).toBe(true);
    } finally {
      rmSync(dir, { recursive: true });
    }
  });

  it('shares one lazy client and disconnects it on module close', async () => {
    const previous = process.env;
    process.env = { MOMENT_DB_PASSWORD: password };
    try {
      const module = await Test.createTestingModule({
        imports: [DatabaseModule],
      }).compile();
      const client = module.get(PrismaService).client;
      const disconnect = jest.spyOn(client, '$disconnect');
      expect(module.get(PrismaService).client).toBe(client);
      await module.close();
      expect(disconnect).toHaveBeenCalledTimes(1);
    } finally {
      process.env = previous;
    }
  });
});
