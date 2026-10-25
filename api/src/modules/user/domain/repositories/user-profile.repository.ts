import { UserProfile } from '../entities/user-profile.entity';

export const USER_PROFILE_REPOSITORY = Symbol('USER_PROFILE_REPOSITORY');

export interface UserProfileRepository {
  findById(id: string): Promise<UserProfile | null>;

  findByUserId(userId: string): Promise<UserProfile | null>;

  save(profile: UserProfile): Promise<UserProfile>;

  delete(id: string): Promise<void>;
}
