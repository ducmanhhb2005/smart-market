import { AppError } from '../../../../shared/application/errors/app-error';

export class InvalidAccessTokenError extends AppError {
  constructor() {
    super('Invalid access token', 'INVALID_ACCESS_TOKEN');
  }
}
