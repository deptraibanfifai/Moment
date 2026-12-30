import { Injectable } from '@nestjs/common';

export function parsePort(value = '3000'): number {
  const port = Number(value);
  if (!/^\d+$/.test(value) || port < 1 || port > 65535) {
    throw new Error('PORT must be an integer from 1 to 65535');
  }
  return port;
}

@Injectable()
export class AppConfig {
  readonly port = parsePort(process.env.PORT);
  readonly name = process.env.APP_NAME?.trim() || 'moment-api';
  readonly environment = process.env.NODE_ENV?.trim() || 'development';
}
