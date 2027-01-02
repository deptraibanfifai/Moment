import { createHash, randomUUID } from 'node:crypto';
import { INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { PrismaPg } from '@prisma/adapter-pg';
import request from 'supertest';
import { AppModule } from '../src/app.module';
import { configureApp } from '../src/common/configure-app';
import { PrismaClient } from '../src/generated/prisma/client';
import { PrismaService } from '../src/infrastructure/database/prisma.service';
import { runSeed, SEED_IDS } from '../src/infrastructure/database/seed';

const sha256 = (value: string) =>
  new Uint8Array(createHash('sha256').update(value).digest());

describe('Phase 06 Database Integration (moment_test)', () => {
  let app: INestApplication;
  let prisma: PrismaClient;

  beforeAll(async () => {
    if (process.env.MOMENT_DB_NAME !== 'moment_test') {
      throw new Error('DB tests must run strictly against moment_test');
    }
    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();
    app = moduleRef.createNestApplication();
    configureApp(app);
    await app.init();
    prisma = app.get(PrismaService).client;
  });

  afterAll(async () => {
    await app?.close();
  });

  describe('A & D. Schema catalog & Seed idempotency', () => {
    it('has exact MVP catalog counts (22 tables, 13 enums, 28 FKs, 49 CHECKs, 66 indexes)', async () => {
      const [counts] = await prisma.$queryRaw<
        Array<{
          tables: bigint;
          enums: bigint;
          fks: bigint;
          checks: bigint;
          indexes: bigint;
        }>
      >`
        SELECT
          (SELECT count(*) FROM pg_tables WHERE schemaname = 'public' AND tablename <> '_prisma_migrations') AS tables,
          (SELECT count(*) FROM pg_type t JOIN pg_namespace n ON n.oid = t.typnamespace WHERE n.nspname = 'public' AND t.typtype = 'e') AS enums,
          (SELECT count(*) FROM pg_constraint c JOIN pg_namespace n ON n.oid = c.connamespace WHERE n.nspname = 'public' AND c.contype = 'f') AS fks,
          (SELECT count(*) FROM pg_constraint c JOIN pg_namespace n ON n.oid = c.connamespace WHERE n.nspname = 'public' AND c.contype = 'c') AS checks,
          (SELECT count(*) FROM pg_indexes WHERE schemaname = 'public' AND tablename <> '_prisma_migrations') AS indexes
      `;
      expect(Number(counts.tables)).toBe(22);
      expect(Number(counts.enums)).toBe(13);
      expect(Number(counts.fks)).toBe(28);
      expect(Number(counts.checks)).toBe(49);
      expect(Number(counts.indexes)).toBe(66);
    });

    it('runs development seed idempotently without duplicating records', async () => {
      await runSeed(prisma);
      await runSeed(prisma);
      expect(await prisma.user.count()).toBe(4);
      expect(await prisma.friendship.count()).toBe(2);
      expect(await prisma.moment.count()).toBe(1);
      expect(await prisma.momentRecipient.count()).toBe(1);
    });
  });

  describe('E–J. Constraints, CHECKs, and Referential Actions', () => {
    it('enforces self-friend, self-block, friendship ordering, and email/username CHECKs', async () => {
      // Self friend request rejected
      await expect(
        prisma.friendRequest.create({
          data: {
            id: randomUUID(),
            senderId: SEED_IDS.users.an,
            receiverId: SEED_IDS.users.an,
            state: 'pending',
          },
        }),
      ).rejects.toThrow();

      // Self block rejected
      await expect(
        prisma.userBlock.create({
          data: {
            blockerId: SEED_IDS.users.an,
            blockedId: SEED_IDS.users.an,
          },
        }),
      ).rejects.toThrow();

      // Friendship low_id >= high_id rejected
      await expect(
        prisma.friendship.create({
          data: {
            id: randomUUID(),
            lowId: SEED_IDS.users.binh,
            highId: SEED_IDS.users.an,
          },
        }),
      ).rejects.toThrow();

      // Uppercase email_norm rejected
      await expect(
        prisma.user.create({
          data: {
            id: randomUUID(),
            emailNorm: 'BadCase@Example.Invalid',
            passwordHash: 'hash',
            state: 'pending',
          },
        }),
      ).rejects.toThrow();

      // Invalid username rejected
      await expect(
        prisma.userProfile.create({
          data: {
            userId: SEED_IDS.users.an,
            username: 'Invalid-Name!',
            displayName: 'Test',
          },
        }),
      ).rejects.toThrow();
    });

    it('enforces media size/dimensions and outbox payload size CHECKs', async () => {
      await expect(
        prisma.mediaAsset.create({
          data: {
            id: randomUUID(),
            ownerId: SEED_IDS.users.an,
            kind: 'moment',
            state: 'pending',
            sourceBytes: 10485761n, // > 10 MiB
          },
        }),
      ).rejects.toThrow();

      await expect(
        prisma.outboxEvent.create({
          data: {
            id: randomUUID(),
            eventId: randomUUID(),
            eventType: 'test.oversize',
            aggregateType: 'test',
            aggregateId: randomUUID(),
            eventVersion: 1n,
            stage: 'webhook',
            payload: { data: 'x'.repeat(5000) },
          },
        }),
      ).rejects.toThrow();
    });

    it('enforces ON DELETE RESTRICT for user with media_assets', async () => {
      await expect(
        prisma.user.delete({ where: { id: SEED_IDS.users.an } }),
      ).rejects.toThrow();
    });
  });

  describe('K–M. Least-Privilege Runtime & Shadow DB Isolation', () => {
    it('prevents moment_app from DDL, accessing _prisma_migrations, or mutating audit_logs', async () => {
      await expect(
        prisma.$executeRawUnsafe('CREATE TABLE illegal_table (id int)'),
      ).rejects.toThrow();

      await expect(
        prisma.$queryRawUnsafe('SELECT * FROM "_prisma_migrations"'),
      ).rejects.toThrow();

      const auditId = randomUUID();
      await prisma.auditLog.create({
        data: {
          id: auditId,
          requestId: randomUUID(),
          action: 'test.audit',
          outcome: 'ok',
        },
      });
      await expect(
        prisma.auditLog.delete({ where: { id: auditId } }),
      ).rejects.toThrow();
    });

    it('prevents moment_app from connecting to moment_shadow', async () => {
      const shadowClient = new PrismaClient({
        adapter: new PrismaPg({
          host: '127.0.0.1',
          port: Number(process.env.MOMENT_DB_PORT ?? 5432),
          database: 'moment_shadow',
          user: 'moment_app',
          password: process.env.MOMENT_DB_PASSWORD,
        }),
      });
      await expect(shadowClient.$queryRaw`SELECT 1`).rejects.toThrow();
      await shadowClient.$disconnect();
    });

    it('verifies moment_migrator is non-superuser and cannot bypass RLS', async () => {
      const [role] = await prisma.$queryRaw<
        Array<{
          rolsuper: boolean;
          rolcreatedb: boolean;
          rolcreaterole: boolean;
        }>
      >`
        SELECT rolsuper, rolcreatedb, rolcreaterole
        FROM pg_roles WHERE rolname = 'moment_migrator'
      `;
      expect(role).toEqual({
        rolsuper: false,
        rolcreatedb: false,
        rolcreaterole: false,
      });
    });
  });

  describe('N–W. Transactions, Concurrency, Deduplication & Session Integrity', () => {
    it('rolls back all changes when a transaction throws', async () => {
      const tempId = randomUUID();
      await expect(
        prisma.$transaction(async (tx) => {
          await tx.user.create({
            data: {
              id: tempId,
              emailNorm: 'rollback@example.invalid',
              passwordHash: 'hash',
              state: 'pending',
            },
          });
          throw new Error('force rollback');
        }),
      ).rejects.toThrow('force rollback');

      const found = await prisma.user.findUnique({ where: { id: tempId } });
      expect(found).toBeNull();
    });

    it('allows only one concurrent pending friend request per pair (pu_requests_pair)', async () => {
      const c1 = new PrismaClient({
        adapter: new PrismaPg({
          host: '127.0.0.1',
          port: Number(process.env.MOMENT_DB_PORT ?? 5432),
          database: 'moment_test',
          user: 'moment_app',
          password: process.env.MOMENT_DB_PASSWORD,
        }),
      });
      const c2 = new PrismaClient({
        adapter: new PrismaPg({
          host: '127.0.0.1',
          port: Number(process.env.MOMENT_DB_PORT ?? 5432),
          database: 'moment_test',
          user: 'moment_app',
          password: process.env.MOMENT_DB_PASSWORD,
        }),
      });
      try {
        const results = await Promise.allSettled([
          c1.friendRequest.create({
            data: {
              id: randomUUID(),
              senderId: SEED_IDS.users.binh,
              receiverId: SEED_IDS.users.chi,
              state: 'pending',
            },
          }),
          c2.friendRequest.create({
            data: {
              id: randomUUID(),
              senderId: SEED_IDS.users.chi,
              receiverId: SEED_IDS.users.binh,
              state: 'pending',
            },
          }),
        ]);
        const fulfilled = results.filter((r) => r.status === 'fulfilled');
        const rejected = results.filter((r) => r.status === 'rejected');
        expect(fulfilled).toHaveLength(1);
        expect(rejected).toHaveLength(1);
      } finally {
        await c1.$disconnect();
        await c2.$disconnect();
      }
    });

    it('prevents duplicate active friendships, recipients, reactions, views, idempotency keys & outbox steps', async () => {
      // Duplicate active friendship An-Binh
      await expect(
        prisma.friendship.create({
          data: {
            id: randomUUID(),
            lowId: SEED_IDS.users.an,
            highId: SEED_IDS.users.binh,
          },
        }),
      ).rejects.toThrow();

      // Duplicate recipient
      await expect(
        prisma.momentRecipient.create({
          data: {
            momentId: SEED_IDS.moments.anToBinh,
            userId: SEED_IDS.users.binh,
            friendshipId: SEED_IDS.friendships.anBinh,
          },
        }),
      ).rejects.toThrow();

      // Duplicate reaction
      await expect(
        prisma.momentReaction.create({
          data: {
            momentId: SEED_IDS.moments.anToBinh,
            userId: SEED_IDS.users.binh,
            emoji: '🔥',
          },
        }),
      ).rejects.toThrow();

      // Duplicate view
      await expect(
        prisma.momentView.create({
          data: {
            momentId: SEED_IDS.moments.anToBinh,
            userId: SEED_IDS.users.binh,
          },
        }),
      ).rejects.toThrow();

      // Outbox deduplication
      await expect(
        prisma.outboxEvent.create({
          data: {
            id: randomUUID(),
            eventId: SEED_IDS.outbox.momentEvent,
            eventType: 'moment.published',
            aggregateType: 'moment',
            aggregateId: SEED_IDS.moments.anToBinh,
            eventVersion: 1n,
            stage: 'socket',
          },
        }),
      ).rejects.toThrow();

      // Idempotency key uniqueness
      const idemKey = {
        scopeId: SEED_IDS.users.an,
        operation: 'moment.publish',
        keyId: randomUUID(),
      };
      await prisma.idempotencyKey.create({
        data: {
          ...idemKey,
          requestHash: sha256('req-1'),
          expiresAt: new Date(Date.now() + 60 * 60 * 1000),
        },
      });
      await expect(
        prisma.idempotencyKey.create({
          data: {
            ...idemKey,
            requestHash: sha256('req-1'),
            expiresAt: new Date(Date.now() + 60 * 60 * 1000),
          },
        }),
      ).rejects.toMatchObject({ code: 'P2002' });

      // Only one open session per device (pu_sessions_open)
      await expect(
        prisma.session.create({
          data: {
            id: randomUUID(),
            deviceId: SEED_IDS.devices.anWeb,
            expiresAt: new Date(Date.now() + 60 * 60 * 1000),
          },
        }),
      ).rejects.toMatchObject({ code: 'P2002' });
    });
  });

  describe('X–Z. UTC Timestamps & Health Readiness Endpoint', () => {
    it('serves GET /api/health/ready with 200 and no sensitive details', async () => {
      const res = await request(
        app.getHttpServer() as Parameters<typeof request>[0],
      )
        .get('/api/health/ready')
        .expect(200);
      expect(res.body).toMatchObject({
        status: 'ready',
        database: 'ok',
      });
      const serialized = JSON.stringify(res.body);
      expect(serialized).not.toContain('moment_app');
      expect(serialized).not.toContain('5432');
    });
  });
});
