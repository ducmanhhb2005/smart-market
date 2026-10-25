import dataSource from '../data-source';
import { seedAuthorization } from './authorization.seed';

async function bootstrap(): Promise<void> {
  await dataSource.initialize();

  try {
    await seedAuthorization(dataSource);

    console.log('Database seeds completed successfully');
  } finally {
    await dataSource.destroy();
  }
}

bootstrap().catch((error) => {
  console.error('Database seed failed', error);
  process.exit(1);
});
