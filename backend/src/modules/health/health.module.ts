import { Module } from '@nestjs/common';
import { AppConfig } from '../../config/app.config';
import { DatabaseModule } from '../../infrastructure/database/database.module';
import { HealthController } from './health.controller';

@Module({
  imports: [DatabaseModule],
  controllers: [HealthController],
  providers: [AppConfig],
})
export class HealthModule {}
