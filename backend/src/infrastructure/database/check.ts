import { NestFactory } from '@nestjs/core';
import { DatabaseModule } from './database.module';
import { PrismaService } from './prisma.service';

type Probe = {
  ok: number;
  db: string;
  role: string;
  read_only: boolean;
  restricted: boolean;
};

async function check(): Promise<void> {
  const app = await NestFactory.createApplicationContext(DatabaseModule, {
    logger: false,
    abortOnError: false,
  });
  try {
    const prisma = app.get(PrismaService).client;
    const [row] = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SET TRANSACTION READ ONLY`;
      return tx.$queryRaw<Probe[]>`
        SELECT 1 AS ok, current_database()::text AS db, current_user::text AS role,
               current_setting('transaction_read_only') = 'on' AS read_only,
               session_user = current_user
               AND NOT (rolsuper OR rolcreatedb OR rolcreaterole OR rolreplication OR rolbypassrls)
               AND has_schema_privilege('public', 'USAGE')
               AND NOT has_schema_privilege('public', 'CREATE')
               AND NOT has_database_privilege(current_database(), 'CREATE,TEMP') AS restricted
        FROM pg_roles WHERE rolname = current_user
      `;
    });
    if (
      row?.ok !== 1 ||
      row.db !== 'moment' ||
      row.role !== 'moment_app' ||
      !row.read_only ||
      !row.restricted
    ) {
      throw new Error('Unexpected database identity or privileges');
    }
    console.log(
      'PASSED — SELECT 1, database=moment, role=moment_app, read-only, restricted privileges',
    );
  } finally {
    await app.close();
  }
}

void check().catch(() => {
  // Driver errors can contain connection details. Never print the raw exception.
  console.error(
    'FAILED — Check PostgreSQL connectivity, runtime credentials and privileges.',
  );
  process.exitCode = 1;
});
