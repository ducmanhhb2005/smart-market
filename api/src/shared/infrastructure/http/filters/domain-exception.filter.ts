import {
  ArgumentsHost,
  Catch,
  ExceptionFilter,
  HttpStatus,
} from '@nestjs/common';

import { ConflictException } from '../../../domain/exceptions/conflict.exception';

@Catch(ConflictException)
export class DomainExceptionFilter implements ExceptionFilter {
  catch(exception: ConflictException, host: ArgumentsHost): void {
    const response = host.switchToHttp().getResponse();

    response.status(HttpStatus.CONFLICT).json({
      statusCode: HttpStatus.CONFLICT,
      message: exception.message,
    });
  }
}
