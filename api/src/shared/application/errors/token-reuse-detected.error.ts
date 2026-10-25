import { AppError } from './app-error';

export class TokenReuseDetectedError extends AppError {
  constructor() {
    super('Refresh token reuse detected', 'TOKEN_REUSE_DETECTED');
  }
}
