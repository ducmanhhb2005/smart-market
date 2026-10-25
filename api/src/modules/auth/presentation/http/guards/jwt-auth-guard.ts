import {
  CanActivate,
  ExecutionContext,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { Request } from 'express';
import { Inject } from '@nestjs/common';
import {
  ACCESS_TOKEN_SERVICE,
  AccessTokenPayload,
  type AccessTokenService,
} from '../../../application/ports/access-token.port';
import { SessionAuthenticationService } from '../../../application/services/session-authentication.service';
import { AuthenticatedUser } from '../../../application/models/authenticated-user';

export interface AuthenticatedRequest extends Request {
  user: AuthenticatedUser;
}

@Injectable()
export class JwtAuthGuard implements CanActivate {
  constructor(
    @Inject(ACCESS_TOKEN_SERVICE)
    private readonly accessTokenService: AccessTokenService,

    private readonly sessionAuthenticationService: SessionAuthenticationService,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const request = context.switchToHttp().getRequest<AuthenticatedRequest>();

    const token = this.extractBearerToken(request);

    if (!token) {
      throw new UnauthorizedException('Authentication required');
    }

    try {
      const payload = await this.accessTokenService.verify(token);

      if (!payload.sub || !payload.sid) {
        throw new UnauthorizedException('Invalid access token');
      }

      await this.sessionAuthenticationService.validateSession(
        payload.sid,
        payload.sub,
      );

      request.user = {
        userId: payload.sub,
        sessionId: payload.sid,
      };

      return true;
    } catch {
      throw new UnauthorizedException('Invalid access token');
    }
  }

  private extractBearerToken(request: Request): string | null {
    const authorization = request.headers.authorization;

    if (!authorization) {
      return null;
    }

    const [type, token] = authorization.split(' ');

    if (type !== 'Bearer' || !token) {
      return null;
    }

    return token;
  }
}
