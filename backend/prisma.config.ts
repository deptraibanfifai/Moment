import { defineConfig } from 'prisma/config';

// CLI-only variables. Never load the Compose environment or reuse the app role.
function migrationUrl(value: string | undefined, database: string) {
  if (!value) return undefined;
  const url = URL.parse(value);
  if (
    !url ||
    !['postgresql:', 'postgres:'].includes(url.protocol) ||
    url.username !== 'moment_migrator' ||
    url.pathname !== '/' + database ||
    [...url.searchParams.keys()].some(
      (key) => key !== 'schema' && key !== 'sslmode',
    )
  ) {
    throw new Error(
      'Check the migration role and database target for ' + database,
    );
  }
  return value;
}

const targetDb =
  process.env.MOMENT_TEST_DB === 'moment_test' ? 'moment_test' : 'moment';

export default defineConfig({
  schema: 'prisma/schema.prisma',
  migrations: { path: 'prisma/migrations' },
  datasource: {
    url: migrationUrl(process.env.MIGRATION_DATABASE_URL, targetDb),
    shadowDatabaseUrl: migrationUrl(
      process.env.SHADOW_DATABASE_URL,
      'moment_shadow',
    ),
  },
});
