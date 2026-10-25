import { Request } from 'express';

import { AuthenticatedUser } from '../../../application/models/authenticated-user';

export interface AuthenticatedRequest extends Request {
  user: AuthenticatedUser;
}
