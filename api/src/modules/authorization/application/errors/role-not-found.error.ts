import { AppError } from '../../../../shared/application/errors/app-error';

export class RoleNotFoundError extends AppError {
  constructor() {
    super('Role not found', 'ROLE_NOT_FOUND');
  }
}
