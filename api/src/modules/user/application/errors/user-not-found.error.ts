import { AppError } from '../../../../shared/application/errors/app-error';

export class UserNotFoundError extends AppError {
  constructor() {
    super('User not found', 'USER_NOT_FOUND');
  }
}
