import { Test, TestingModule } from '@nestjs/testing';
import { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { App } from 'supertest/types';
import { AppModule } from './../src/app.module';

describe('Market API (e2e)', () => {
  let app: INestApplication<App>;

  beforeEach(async () => {
    const moduleFixture: TestingModule = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();

    app = moduleFixture.createNestApplication();
    await app.init();
  });

  it('requires a session for market and admin data', async () => {
    await request(app.getHttpServer()).get('/market').expect(401);
    await request(app.getHttpServer()).get('/market-admin').expect(401);
  });

  afterEach(async () => {
    await app.close();
  });
});
