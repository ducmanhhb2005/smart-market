import { AppError } from './app-error';

export class ForbiddenError extends AppError {
  constructor() {
    super('Forbidden', 'FORBIDDEN');
  }
}
