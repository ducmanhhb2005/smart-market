import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { AuthorizationModule } from '../authorization/infrastructure/authorization.module';
import { MarketController } from './market.controller';
import { MarketService } from './market.service';
import { MarketAdminController } from './market-admin.controller';
import { MarketAdminService } from './market-admin.service';
import { MarketAiService } from './market-ai.service';

@Module({
  imports: [AuthModule, AuthorizationModule],
  controllers: [MarketController, MarketAdminController],
  providers: [MarketService, MarketAdminService, MarketAiService],
})
export class MarketModule {}
