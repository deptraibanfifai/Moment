import { Controller, Get, Header } from '@nestjs/common';
import { AppConfig } from '../../config/app.config';

@Controller('health')
export class HealthController {
  constructor(private readonly config: AppConfig) {}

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
}
