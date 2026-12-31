import { createHash } from 'node:crypto';
import { NestFactory } from '@nestjs/core';
import { PrismaClient } from '../../generated/prisma/client';
import { DatabaseModule } from './database.module';
import { PrismaService } from './prisma.service';

export const SEED_IDS = {
  users: {
    an: '00000000-0000-4000-8000-000000000001',
    binh: '00000000-0000-4000-8000-000000000002',
    chi: '00000000-0000-4000-8000-000000000003',
    duy: '00000000-0000-4000-8000-000000000004',
  },
  devices: {
    anWeb: '00000000-0000-4000-8000-000000000101',
    binhWeb: '00000000-0000-4000-8000-000000000102',
  },
  installs: {
    anWeb: '00000000-0000-4000-8000-000000000201',
    binhWeb: '00000000-0000-4000-8000-000000000202',
  },
  sessions: {
    an: '00000000-0000-4000-8000-000000000301',
    binh: '00000000-0000-4000-8000-000000000302',
  },
  refreshTokens: {
    an: '00000000-0000-4000-8000-000000000401',
    binh: '00000000-0000-4000-8000-000000000402',
  },
  friendships: {
    anBinh: '00000000-0000-4000-8000-000000000501',
    anDuyEnded: '00000000-0000-4000-8000-000000000502',
  },
  friendRequests: {
    chiToAn: '00000000-0000-4000-8000-000000000601',
  },
  media: {
    anMomentAsset: '00000000-0000-4000-8000-000000000701',
  },
  moments: {
    anToBinh: '00000000-0000-4000-8000-000000000801',
  },
  notifications: {
    binhMomentNotice: '00000000-0000-4000-8000-000000000901',
    binhNoticeEvent: '00000000-0000-4000-8000-000000000902',
    binhDelivery: '00000000-0000-4000-8000-000000000903',
  },
  outbox: {
    momentPublished: '00000000-0000-4000-8000-000000001001',
    momentEvent: '00000000-0000-4000-8000-000000001002',
  },
} as const;

function sha256Bytes(input: string): Uint8Array<ArrayBuffer> {
  return new Uint8Array(createHash('sha256').update(input).digest());
}

export async function runSeed(prisma: PrismaClient): Promise<void> {
  if (process.env.NODE_ENV === 'production') {
    throw new Error('Refusing to run development seed in production');
  }

  const now = new Date('2026-12-31T00:00:00.000Z');
  const expiresAt = new Date('2027-01-30T00:00:00.000Z');
  // Placeholder non-usable Argon2id format string for seed/test only
  const dummyHash = '$argon2id$v=19$m=65536,t=3,p=1$c2VlZF9zYWx0$c2VlZF9oYXNo';

  await prisma.$transaction(async (tx) => {
    const userSpecs = [
      {
        id: SEED_IDS.users.an,
        email: 'an@example.invalid',
        username: 'an_dev',
        display: 'An (Dev)',
      },
      {
        id: SEED_IDS.users.binh,
        email: 'binh@example.invalid',
        username: 'binh_dev',
        display: 'Binh (Dev)',
      },
      {
        id: SEED_IDS.users.chi,
        email: 'chi@example.invalid',
        username: 'chi_dev',
        display: 'Chi (Dev)',
      },
      {
        id: SEED_IDS.users.duy,
        email: 'duy@example.invalid',
        username: 'duy_dev',
        display: 'Duy (Dev)',
      },
    ];

    for (const u of userSpecs) {
      await tx.user.upsert({
        where: { id: u.id },
        update: {},
        create: {
          id: u.id,
          emailNorm: u.email,
          passwordHash: dummyHash,
          state: 'active',
          verifiedAt: now,
          syncHead: u.id === SEED_IDS.users.binh ? 1n : 0n,
        },
      });
      await tx.userProfile.upsert({
        where: { userId: u.id },
        update: {},
        create: {
          userId: u.id,
          username: u.username,
          displayName: u.display,
          bio: 'Seed development account',
        },
      });
      await tx.userSetting.upsert({
        where: { userId: u.id },
        update: {},
        create: {
          userId: u.id,
          searchable: true,
          allowRequests: true,
          theme: 'system',
        },
      });
    }

    await tx.device.upsert({
      where: { id: SEED_IDS.devices.anWeb },
      update: {},
      create: {
        id: SEED_IDS.devices.anWeb,
        userId: SEED_IDS.users.an,
        installationId: SEED_IDS.installs.anWeb,
        platform: 'web',
        label: 'An Chrome Web',
      },
    });
    await tx.device.upsert({
      where: { id: SEED_IDS.devices.binhWeb },
      update: {},
      create: {
        id: SEED_IDS.devices.binhWeb,
        userId: SEED_IDS.users.binh,
        installationId: SEED_IDS.installs.binhWeb,
        platform: 'web',
        label: 'Binh Chrome Web',
      },
    });

    await tx.session.upsert({
      where: { id: SEED_IDS.sessions.an },
      update: {},
      create: {
        id: SEED_IDS.sessions.an,
        deviceId: SEED_IDS.devices.anWeb,
        expiresAt,
        createdAt: now,
      },
    });
    await tx.session.upsert({
      where: { id: SEED_IDS.sessions.binh },
      update: {},
      create: {
        id: SEED_IDS.sessions.binh,
        deviceId: SEED_IDS.devices.binhWeb,
        expiresAt,
        createdAt: now,
      },
    });

    await tx.refreshToken.upsert({
      where: { id: SEED_IDS.refreshTokens.an },
      update: {},
      create: {
        id: SEED_IDS.refreshTokens.an,
        sessionId: SEED_IDS.sessions.an,
        generation: 0,
        tokenHash: sha256Bytes('seed-refresh-an-0'),
        expiresAt,
        createdAt: now,
      },
    });
    await tx.refreshToken.upsert({
      where: { id: SEED_IDS.refreshTokens.binh },
      update: {},
      create: {
        id: SEED_IDS.refreshTokens.binh,
        sessionId: SEED_IDS.sessions.binh,
        generation: 0,
        tokenHash: sha256Bytes('seed-refresh-binh-0'),
        expiresAt,
        createdAt: now,
      },
    });

    await tx.friendship.upsert({
      where: { id: SEED_IDS.friendships.anBinh },
      update: {},
      create: {
        id: SEED_IDS.friendships.anBinh,
        lowId: SEED_IDS.users.an,
        highId: SEED_IDS.users.binh,
        startedAt: now,
      },
    });
    await tx.friendship.upsert({
      where: { id: SEED_IDS.friendships.anDuyEnded },
      update: {},
      create: {
        id: SEED_IDS.friendships.anDuyEnded,
        lowId: SEED_IDS.users.an,
        highId: SEED_IDS.users.duy,
        startedAt: now,
        endedAt: now,
        endReason: 'unfriend',
      },
    });

    await tx.friendRequest.upsert({
      where: { id: SEED_IDS.friendRequests.chiToAn },
      update: {},
      create: {
        id: SEED_IDS.friendRequests.chiToAn,
        senderId: SEED_IDS.users.chi,
        receiverId: SEED_IDS.users.an,
        state: 'pending',
      },
    });

    await tx.userBlock.upsert({
      where: {
        blockerId_blockedId: {
          blockerId: SEED_IDS.users.chi,
          blockedId: SEED_IDS.users.duy,
        },
      },
      update: {},
      create: {
        blockerId: SEED_IDS.users.chi,
        blockedId: SEED_IDS.users.duy,
      },
    });

    await tx.mediaAsset.upsert({
      where: { id: SEED_IDS.media.anMomentAsset },
      update: {},
      create: {
        id: SEED_IDS.media.anMomentAsset,
        ownerId: SEED_IDS.users.an,
        kind: 'moment',
        state: 'ready',
        sourceMime: 'image/jpeg',
        sourceBytes: 512000n,
        sourceWidth: 1600,
        sourceHeight: 1600,
        sourceChecksum: sha256Bytes('seed-source-image'),
      },
    });

    await tx.mediaVariant.upsert({
      where: {
        assetId_kind: {
          assetId: SEED_IDS.media.anMomentAsset,
          kind: 'display',
        },
      },
      update: {},
      create: {
        assetId: SEED_IDS.media.anMomentAsset,
        kind: 'display',
        storageKey: 'seed/moments/an-01-display.webp',
        mimeType: 'image/webp',
        byteSize: 180000n,
        width: 1600,
        height: 1600,
        checksum: sha256Bytes('seed-display-webp'),
      },
    });
    await tx.mediaVariant.upsert({
      where: {
        assetId_kind: {
          assetId: SEED_IDS.media.anMomentAsset,
          kind: 'thumbnail',
        },
      },
      update: {},
      create: {
        assetId: SEED_IDS.media.anMomentAsset,
        kind: 'thumbnail',
        storageKey: 'seed/moments/an-01-thumb.webp',
        mimeType: 'image/webp',
        byteSize: 32000n,
        width: 320,
        height: 320,
        checksum: sha256Bytes('seed-thumb-webp'),
      },
    });

    await tx.moment.upsert({
      where: { id: SEED_IDS.moments.anToBinh },
      update: {},
      create: {
        id: SEED_IDS.moments.anToBinh,
        assetId: SEED_IDS.media.anMomentAsset,
        caption: 'Private seed moment from An to Binh',
        publishedAt: now,
      },
    });

    await tx.momentRecipient.upsert({
      where: {
        momentId_userId: {
          momentId: SEED_IDS.moments.anToBinh,
          userId: SEED_IDS.users.binh,
        },
      },
      update: {},
      create: {
        momentId: SEED_IDS.moments.anToBinh,
        userId: SEED_IDS.users.binh,
        friendshipId: SEED_IDS.friendships.anBinh,
      },
    });

    await tx.momentView.upsert({
      where: {
        momentId_userId: {
          momentId: SEED_IDS.moments.anToBinh,
          userId: SEED_IDS.users.binh,
        },
      },
      update: {},
      create: {
        momentId: SEED_IDS.moments.anToBinh,
        userId: SEED_IDS.users.binh,
        firstViewedAt: now,
        lastViewedAt: now,
      },
    });

    await tx.momentReaction.upsert({
      where: {
        momentId_userId: {
          momentId: SEED_IDS.moments.anToBinh,
          userId: SEED_IDS.users.binh,
        },
      },
      update: {},
      create: {
        momentId: SEED_IDS.moments.anToBinh,
        userId: SEED_IDS.users.binh,
        emoji: '❤️',
        version: 1n,
      },
    });

    await tx.notification.upsert({
      where: { id: SEED_IDS.notifications.binhMomentNotice },
      update: {},
      create: {
        id: SEED_IDS.notifications.binhMomentNotice,
        userId: SEED_IDS.users.binh,
        actorId: SEED_IDS.users.an,
        kind: 'moment',
        momentId: SEED_IDS.moments.anToBinh,
        sourceEventId: SEED_IDS.notifications.binhNoticeEvent,
      },
    });

    await tx.notificationDelivery.upsert({
      where: { id: SEED_IDS.notifications.binhDelivery },
      update: {},
      create: {
        id: SEED_IDS.notifications.binhDelivery,
        notificationId: SEED_IDS.notifications.binhMomentNotice,
        sessionId: SEED_IDS.sessions.binh,
        tokenVersion: 0,
        state: 'skipped',
      },
    });

    await tx.outboxEvent.upsert({
      where: { id: SEED_IDS.outbox.momentPublished },
      update: {},
      create: {
        id: SEED_IDS.outbox.momentPublished,
        eventId: SEED_IDS.outbox.momentEvent,
        eventType: 'moment.published',
        aggregateType: 'moment',
        aggregateId: SEED_IDS.moments.anToBinh,
        eventVersion: 1n,
        stage: 'socket',
        payload: { schemaVersion: 1, momentId: SEED_IDS.moments.anToBinh },
        status: 'processed',
        processedAt: now,
      },
    });

    await tx.syncEvent.upsert({
      where: {
        userId_seq: {
          userId: SEED_IDS.users.binh,
          seq: 1n,
        },
      },
      update: {},
      create: {
        userId: SEED_IDS.users.binh,
        seq: 1n,
        eventId: SEED_IDS.outbox.momentEvent,
        entityType: 'moment',
        entityId: SEED_IDS.moments.anToBinh,
        action: 'upsert',
        version: 1n,
      },
    });
  });
}

async function main(): Promise<void> {
  const app = await NestFactory.createApplicationContext(DatabaseModule, {
    logger: false,
    abortOnError: false,
  });
  try {
    const prisma = app.get(PrismaService).client;
    await runSeed(prisma);
    console.log('PASSED — Development seed applied idempotently.');
  } finally {
    await app.close();
  }
}

if (require.main === module) {
  void main().catch((err: unknown) => {
    console.error(
      'FAILED — Seed error:',
      err instanceof Error ? err.message : 'Unknown error',
    );
    process.exitCode = 1;
  });
}
