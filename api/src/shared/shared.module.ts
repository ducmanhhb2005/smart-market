import { Global, Module } from '@nestjs/common';

import { UNIT_OF_WORK } from './application/transaction/unit-of-work';
import { TypeOrmUnitOfWork } from './infrastructure/database/typeorm-unit-of-work.service';
import { ID_GENERATOR } from '../modules/auth/application/ports/id-generator.port';
import { UuidIdGeneratorService } from './infrastructure/id/uuid-id-generator.service';

@Global()
@Module({
  providers: [
    {
      provide: UNIT_OF_WORK,
      useClass: TypeOrmUnitOfWork,
    },
    {
      provide: ID_GENERATOR,
      useClass: UuidIdGeneratorService,
    },
  ],
  exports: [UNIT_OF_WORK, ID_GENERATOR],
})
export class SharedModule {}
