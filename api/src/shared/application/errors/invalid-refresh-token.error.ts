import { AppError } from './app-error';
export class InvalidRefreshTokenError extends AppError {
  constructor() {
    super('Invalid refresh token', 'INVALID_REFRESH_TOKEN');
  }
}
