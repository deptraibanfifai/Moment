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

  async onModuleDestroy(): Promise<void> {
    await this.instance?.$disconnect();
  }
}
