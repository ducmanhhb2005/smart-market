import { NestFactory } from '@nestjs/core';
import { ConfigService } from '@nestjs/config';

import { AppModule } from './app.module';
import { ValidationPipe } from '@nestjs/common';
import { AppExceptionFilter } from './shared/infrastructure/http/filters/app-exception.filter';

async function bootstrap() {
  const app = await NestFactory.create(AppModule);

  const configService = app.get(ConfigService);

  const apiPrefix = configService.getOrThrow<string>('app.apiPrefix');

  const apiVersion = configService.getOrThrow<string>('app.apiVersion');

  app.setGlobalPrefix(`${apiPrefix}/${apiVersion}`);
  const origins = configService
    .getOrThrow<string>('cors.origin')
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean);
  app.enableCors({ origin: origins });
  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      forbidNonWhitelisted: true,
      transform: true,
      transformOptions: {
        enableImplicitConversion: true,
      },
    }),
  );
  app.useGlobalFilters(new AppExceptionFilter());

  await app.listen(configService.getOrThrow<number>('app.port'));
}

void bootstrap().catch((error: unknown) => {
  process.exitCode = 1;
  console.error(error);
});
