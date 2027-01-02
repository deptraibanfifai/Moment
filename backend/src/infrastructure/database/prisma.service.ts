import { Injectable, type OnModuleDestroy } from '@nestjs/common';
import { PrismaPg } from '@prisma/adapter-pg';
import { PrismaClient } from '../../generated/prisma/client';
import { runtimeDatabase } from './database.config';

@Injectable()
export class PrismaService implements OnModuleDestroy {
  private instance?: PrismaClient;

  // Keep the process health endpoint independent of database availability.
  get client(): PrismaClient {
    this.instance ??= new PrismaClient({
      adapter: new PrismaPg(runtimeDatabase(process.env)),
      log: [],
    });
    return this.instance;
  }

  async checkReadiness(timeoutMs = 2000): Promise<boolean> {
    let timer: NodeJS.Timeout | undefined;
    try {
      const probe = this.client.$transaction(async (tx) => {
        await tx.$executeRaw`SET LOCAL statement_timeout = '1500ms'`;
        await tx.$executeRaw`SET TRANSACTION READ ONLY`;
        return tx.$queryRaw<Array<{ ok: number }>>`SELECT 1 AS ok`;
      });
      const timeout = new Promise<never>((_, reject) => {
        timer = setTimeout(
          () => reject(new Error('DB readiness timeout')),
          timeoutMs,
        );
      });
      const rows = await Promise.race([probe, timeout]);
      return rows[0]?.ok === 1;
    } catch {
      return false;
    } finally {
      if (timer) {
        clearTimeout(timer);
      }
    }
  }

  async onModuleDestroy(): Promise<void> {
    await this.instance?.$disconnect();
  }
}
