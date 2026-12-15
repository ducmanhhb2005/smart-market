import * as Joi from 'joi';

export const envValidationSchema = Joi.object({
  APP_NAME: Joi.string().default('backend'),

  APP_ENV: Joi.string()
    .valid('development', 'test', 'staging', 'production')
    .required(),

  APP_PORT: Joi.number().port().default(3000),

  APP_API_PREFIX: Joi.string().default('api'),

  APP_API_VERSION: Joi.string().default('v1'),

  DATABASE_HOST: Joi.string().hostname().required(),

  DATABASE_PORT: Joi.number().port().default(5432),

  DATABASE_NAME: Joi.string().required(),

  DATABASE_USERNAME: Joi.string().required(),

  DATABASE_PASSWORD: Joi.string().allow('').required(),

  DATABASE_SSL: Joi.boolean().truthy('true').falsy('false').default(false),

  DATABASE_POOL_MIN: Joi.number().integer().min(0).default(2),

  DATABASE_POOL_MAX: Joi.number().integer().min(1).default(10),

  REDIS_HOST: Joi.string().hostname().required(),

  REDIS_PORT: Joi.number().port().default(6379),

  REDIS_PASSWORD: Joi.string().allow('').optional(),

  REDIS_DB: Joi.number().integer().min(0).default(0),

  JWT_ACCESS_SECRET: Joi.string().min(32).required(),

  JWT_ACCESS_EXPIRES_IN: Joi.string().required(),

  JWT_REFRESH_SECRET: Joi.string().min(32).required(),

  JWT_REFRESH_EXPIRES_IN: Joi.string().required(),

  CORS_ORIGIN: Joi.string().required(),

  LOG_LEVEL: Joi.string()
    .valid('fatal', 'error', 'warn', 'info', 'debug', 'trace')
    .default('info'),

  OPENAI_API_KEY: Joi.string().trim().allow('').optional(),
  OPENAI_MODEL: Joi.string().trim().default('gpt-6.1-terra'),
})
  .options({
    allowUnknown: false,
    abortEarly: false,
  })
  .unknown(true);
