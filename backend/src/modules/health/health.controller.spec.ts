import { Test } from '@nestjs/testing';
import { AppConfig } from '../../config/app.config';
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
});
