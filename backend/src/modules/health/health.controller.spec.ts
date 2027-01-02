import { ServiceUnavailableException } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { AppConfig } from '../../config/app.config';
import { PrismaService } from '../../infrastructure/database/prisma.service';
import { HealthController } from './health.controller';
import { HealthModule } from './health.module';

describe('HealthController', () => {
  afterEach(() => {
    jest.useRealTimers();
  });

  it('returns the current UTC time on each request', async () => {
    const module = await Test.createTestingModule({
      imports: [HealthModule],
    })
      .overrideProvider(AppConfig)
      .useValue({ name: 'moment-api' })
      .compile();
    const controller = module.get(HealthController);
    jest.useFakeTimers({ now: 0 });
    expect(controller.check()).toEqual({
      status: 'ok',
      service: 'moment-api',
      version: '0.1.0',
      timestamp: '1970-01-01T00:00:00.000Z',
    });
    jest.advanceTimersByTime(1000);
    expect(controller.check().timestamp).toBe('1970-01-01T00:00:01.000Z');
    await module.close();
  });

  it('returns ready when database probe succeeds', async () => {
    const module = await Test.createTestingModule({
      imports: [HealthModule],
    })
      .overrideProvider(AppConfig)
      .useValue({ name: 'moment-api' })
      .overrideProvider(PrismaService)
      .useValue({ checkReadiness: jest.fn().mockResolvedValue(true) })
      .compile();
    const controller = module.get(HealthController);
    jest.useFakeTimers({ now: 0 });
    await expect(controller.ready()).resolves.toEqual({
      status: 'ready',
      service: 'moment-api',
      database: 'ok',
      timestamp: '1970-01-01T00:00:00.000Z',
    });
    await module.close();
  });

  it('throws 503 without internal details when database probe fails', async () => {
    const module = await Test.createTestingModule({
      imports: [HealthModule],
    })
      .overrideProvider(AppConfig)
      .useValue({ name: 'moment-api' })
      .overrideProvider(PrismaService)
      .useValue({ checkReadiness: jest.fn().mockResolvedValue(false) })
      .compile();
    const controller = module.get(HealthController);
    jest.useFakeTimers({ now: 0 });
    await expect(controller.ready()).rejects.toThrow(
      ServiceUnavailableException,
    );
    await module.close();
  });
});
