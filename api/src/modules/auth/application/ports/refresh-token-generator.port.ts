export const REFRESH_TOKEN_GENERATOR = Symbol('REFRESH_TOKEN_GENERATOR');

export interface RefreshTokenGenerator {
  generate(): string;

  hash(token: string): string;

  verify(token: string, hash: string): boolean;
}
