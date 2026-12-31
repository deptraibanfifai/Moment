import {
  Controller,
  Get,
  Header,
  Optional,
  ServiceUnavailableException,
} from '@nestjs/common';
import { AppConfig } from '../../config/app.config';
import { PrismaService } from '../../infrastructure/database/prisma.service';

@Controller('health')
export class HealthController {
  constructor(
    private readonly config: AppConfig,
    @Optional() private readonly prisma?: PrismaService,
  ) {}

  @Get()
  @Header('Cache-Control', 'no-store')
  check() {
    return {
      status: 'ok',
      service: this.config.name,
      version: '0.1.0',
      timestamp: new Date().toISOString(),
    };
  }

  @Get('ready')
  @Header('Cache-Control', 'no-store')
  async ready() {
    const timestamp = new Date().toISOString();
    const isReady = this.prisma ? await this.prisma.checkReadiness() : false;
    if (!isReady) {
      throw new ServiceUnavailableException({
        status: 'not_ready',
        service: this.config.name,
        database: 'unavailable',
        timestamp,
      });
    }
    return {
      status: 'ready',
      service: this.config.name,
      database: 'ok',
      timestamp,
    };
  }
}
