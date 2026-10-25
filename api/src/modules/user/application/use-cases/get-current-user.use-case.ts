import { Inject, Injectable } from '@nestjs/common';

import {
  USER_REPOSITORY,
  type UserRepository,
} from '../../domain/repositories/user.repository';

import { User } from '../../domain/entities/user.entity';

import { UserNotFoundError } from '../errors/user-not-found.error';

export interface GetCurrentUserInput {
  userId: string;
}

export interface GetCurrentUserOutput {
  user: User;
}

@Injectable()
export class GetCurrentUserUseCase {
  constructor(
    @Inject(USER_REPOSITORY)
    private readonly userRepository: UserRepository,
  ) {}

  async execute(input: GetCurrentUserInput): Promise<GetCurrentUserOutput> {
    console.log('input:', input);
    const user = await this.userRepository.findById(input.userId);

    console.log('user :', user);

    if (!user) {
      throw new UserNotFoundError();
    }

    return {
      user,
    };
  }
}
