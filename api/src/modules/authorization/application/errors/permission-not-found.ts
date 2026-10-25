import { AppError } from '../../../../shared/application/errors/app-error';

export class PermissionNotFoundError extends AppError {
  constructor() {
    super('Permission not found', 'PERMISSION_NOT_FOUND');
  }
}
