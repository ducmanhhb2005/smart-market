import { AppError } from '../../../../shared/application/errors/app-error';

export class UserProfileNotFoundError extends AppError {
  constructor() {
    super('User profile not found', 'USER_PROFILE_NOT_FOUND');
  }
}
