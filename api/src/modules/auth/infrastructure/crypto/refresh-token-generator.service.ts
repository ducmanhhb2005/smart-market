import { Injectable } from '@nestjs/common';
import { createHash, randomBytes } from 'crypto';
import { RefreshTokenGenerator } from '../../application/ports/refresh-token-generator.port';

@Injectable()
export class RefreshTokenGeneratorService implements RefreshTokenGenerator {
  generate(): string {
    return randomBytes(64).toString('base64url');
  }

  hash(token: string): string {
    return createHash('sha256').update(token).digest('hex');
  }

  verify(token: string, hash: string): boolean {
    return this.hash(token) === hash;
  }
}
