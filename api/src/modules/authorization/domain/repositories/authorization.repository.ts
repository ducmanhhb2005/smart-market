export const AUTHORIZATION_REPOSITORY = Symbol('AUTHORIZATION_REPOSITORY');

export interface AuthorizationRepository {
  userHasPermission(userId: string, permissionCode: string): Promise<boolean>;
}
