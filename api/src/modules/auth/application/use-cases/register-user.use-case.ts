import { Injectable, Inject } from '@nestjs/common';

import { ID_GENERATOR, type IdGenerator } from '../ports/id-generator.port';

import {
  PASSWORD_HASHER,
  type PasswordHasher,
} from '../ports/password-hasher.port';
import { User } from '../../../user/domain/entities/user.entity';
import {
  USER_REPOSITORY,
  type UserRepository,
} from '../../../user/domain/repositories/user.repository';
import { ConflictError } from '../../../../shared/application/errors/conflict.error';

export interface RegisterUserInput {
  email: string;
  password: string;
  username?: string;
}

export interface RegisterUserOutput {
  user: User;
}

@Injectable()
export class RegisterUserUseCase {
  constructor(
    @Inject(USER_REPOSITORY)
    private readonly userRepository: UserRepository,

    @Inject(PASSWORD_HASHER)
    private readonly passwordHasher: PasswordHasher,

    @Inject(ID_GENERATOR)
    private readonly idGenerator: IdGenerator,
  ) {}

  async execute(input: RegisterUserInput): Promise<RegisterUserOutput> {
    const email = input.email.trim().toLowerCase();
    const username = input.username?.trim() || undefined;

    const emailExists = await this.userRepository.existsByEmail(email);

    if (emailExists) {
      throw new ConflictError('Email is already registered');
    }

    if (username) {
      const usernameExists =
        await this.userRepository.existsByUsername(username);

      if (usernameExists) {
        throw new ConflictError('Username is already taken');
      }
    }

    const passwordHash = await this.passwordHasher.hash(input.password);

    const user = User.create({
      id: this.idGenerator.generate(),
      email,
      username,
      passwordHash,
    });

    const savedUser = await this.userRepository.save(user);

    return {
      user: savedUser,
    };
  }
}
