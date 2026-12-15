import {
  BadRequestException,
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  UploadedFile,
  UseGuards,
  UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import type { AuthenticatedUser } from '../auth/application/models/authenticated-user';
import { CurrentUser } from '../auth/presentation/http/decorators/current-user.decorator';
import { JwtAuthGuard } from '../auth/presentation/http/guards/jwt-auth-guard';
import { MarketService } from './market.service';

@Controller('market')
@UseGuards(JwtAuthGuard)
export class MarketController {
  constructor(private readonly market: MarketService) {}

  @Get()
  view(@CurrentUser() user: AuthenticatedUser) {
    return this.market.view(user.userId);
  }

  @Get('report')
  report(
    @CurrentUser() user: AuthenticatedUser,
    @Query('from') from?: string,
    @Query('to') to?: string,
  ) {
    return this.market.report(user.userId, { from, to });
  }

  @Post('actions')
  act(@CurrentUser() user: AuthenticatedUser, @Body() body: unknown) {
    return this.market.act(user.userId, body);
  }

  @Post('ai/suggest')
  suggest(@CurrentUser() user: AuthenticatedUser, @Body() body: unknown) {
    return this.market.suggest(user.userId, body);
  }

  @Get('images/:id')
  image(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.market.image(user.userId, id);
  }

  @Post('recipes/photo')
  @UseInterceptors(
    FileInterceptor('photo', {
      limits: {
        fileSize: 2 * 1024 * 1024,
        files: 1,
        fields: 1,
        fieldSize: 65536,
      },
    }),
  )
  saveRecipeWithPhoto(
    @CurrentUser() user: AuthenticatedUser,
    @Body('recipe') recipe: string,
    @UploadedFile() photo?: { buffer: Buffer },
  ) {
    let payload: unknown;
    try {
      payload = JSON.parse(recipe);
    } catch {
      throw new BadRequestException('Dữ liệu công thức không hợp lệ.');
    }
    if (!photo?.buffer?.length)
      throw new BadRequestException('Vui lòng chọn ảnh.');
    return this.market.act(
      user.userId,
      { action: 'recipe.save', payload },
      photo.buffer,
    );
  }
}
