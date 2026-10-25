import { StringValue } from 'ms';

export interface AppConfig {
  app: {
    name: string;
    environment: string;
    port: number;
    apiPrefix: string;
    apiVersion: string;
  };

  auth: {
    refreshTokenTtlDays: number;
    sessionTtlDays: number;
  };

  database: {
    host: string;
    port: number;
    name: string;
    username: string;
    password: string;
    ssl: boolean;
    pool: {
      min: number;
      max: number;
    };
  };

  redis: {
    host: string;
    port: number;
    password?: string;
    db: number;
  };

  jwt: {
    accessSecret: string;
    accessExpiresIn: StringValue;
    refreshSecret: string;
    refreshExpiresIn: StringValue;
  };

  cors: {
    origin: string;
  };

  logging: {
    level: string;
  };
}

export interface DataBaseConfig {
  host: string;
  port: number;
  name: string;
  username: string;
  password: string;
  ssl: boolean;
  pool: {
    min: number;
    max: number;
  };
}

export default () => ({
  app: {
    name: process.env.APP_NAME ?? 'backend',
    environment: process.env.APP_ENV ?? 'development',
    port: Number(process.env.APP_PORT ?? 3000),
    apiPrefix: process.env.APP_API_PREFIX ?? 'api',
    apiVersion: process.env.APP_API_VERSION ?? 'v1',
  },

  auth: {
    refreshTokenTtlDays: Number(process.env.AUTH_REFRESH_TOKEN_TTL_DAYS ?? 30),
    sessionTtlDays: Number(process.env.AUTH_SESSION_TTL_DAYS ?? 30),
  },

  database: {
    host: process.env.DATABASE_HOST,
    port: Number(process.env.DATABASE_PORT ?? 5432),
    name: process.env.DATABASE_NAME,
    username: process.env.DATABASE_USERNAME,
    password: process.env.DATABASE_PASSWORD,
    ssl: process.env.DATABASE_SSL === 'true',
    pool: {
      min: Number(process.env.DATABASE_POOL_MIN ?? 2),
      max: Number(process.env.DATABASE_POOL_MAX ?? 10),
    },
  },

  redis: {
    host: process.env.REDIS_HOST,
    port: Number(process.env.REDIS_PORT ?? 6379),
    password: process.env.REDIS_PASSWORD || undefined,
    db: Number(process.env.REDIS_DB ?? 0),
  },

  jwt: {
    accessSecret: process.env.JWT_ACCESS_SECRET,
    accessExpiresIn: process.env.JWT_ACCESS_EXPIRES_IN ?? '15m',
    refreshSecret: process.env.JWT_REFRESH_SECRET,
    refreshExpiresIn: process.env.JWT_REFRESH_EXPIRES_IN ?? '30d',
  },

  cors: {
    origin: process.env.CORS_ORIGIN,
  },

  logging: {
    level: process.env.LOG_LEVEL ?? 'info',
  },
});
