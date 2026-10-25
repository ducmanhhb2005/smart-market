import { TypeOrmModuleOptions } from '@nestjs/typeorm';

import { AppConfig, DataBaseConfig } from '../config/configuration';

export const createDatabaseConfig = (
  config: DataBaseConfig,
): TypeOrmModuleOptions => ({
  type: 'postgres',
  host: config.host,
  port: config.port,
  username: config.username,
  password: config.password,
  database: config.name,

  autoLoadEntities: true,

  synchronize: false,

  // logging:
  //   config.app.environment === 'development' ? ['error', 'warn'] : ['error'],

  ssl: config.ssl
    ? {
        rejectUnauthorized: false,
      }
    : false,

  extra: {
    min: config.pool.min,
    max: config.pool.max,
  },
});
