import { AppError } from '../../../../shared/application/errors/app-error';

export class SystemRoleError extends AppError {
  constructor() {
    super(
      'System roles cannot be modified or deleted',
      'SYSTEM_ROLE_PROTECTED',
    );
  }
}
