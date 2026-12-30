import type { INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import request from 'supertest';
import type { App } from 'supertest/types';
import { AppModule } from '../src/app.module';
import { configureApp } from '../src/common/configure-app';

describe('Health API', () => {
  let app: INestApplication<App>;

  beforeAll(async () => {
    const fixture = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();
    app = fixture.createNestApplication();
    configureApp(app);
    await app.init();
  });

  afterAll(async () => {
    await app.close();
  });

  it('GET /api/health returns the process status only', async () => {
    const response = await request(app.getHttpServer())
      .get('/api/health')
      .expect(200)
      .expect('Content-Type', /json/)
      .expect('Cache-Control', 'no-store');

    const body: unknown = response.body;
    if (
      typeof body !== 'object' ||
      !body ||
      !('timestamp' in body) ||
      typeof body.timestamp !== 'string'
    ) {
      throw new Error('Missing timestamp');
    }
    expect(body).toEqual({
      status: 'ok',
      service: process.env.APP_NAME?.trim() || 'moment-api',
      version: '0.1.0',
      timestamp: new Date(body.timestamp).toISOString(),
    });
  });

  it('does not expose the unprefixed endpoint', () =>
    request(app.getHttpServer()).get('/health').expect(404));
});
