import { existsSync } from 'node:fs';
import { Logger } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { AppModule } from './app.module';
import { configureApp } from './common/configure-app';
import { AppConfig } from './config/app.config';

async function bootstrap(): Promise<void> {
  if (existsSync('.env')) {
    process.loadEnvFile();
  }

  const app = await NestFactory.create(AppModule);
  const config = app.get(AppConfig);
  configureApp(app);
  app.enableShutdownHooks();
  await app.listen(config.port);
  Logger.log(
    `${config.name} (${config.environment}) listening on port ${config.port}`,
    'Bootstrap',
  );
}

void bootstrap();
