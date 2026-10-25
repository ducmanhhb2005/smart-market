import { Inject, Injectable } from '@nestjs/common';

import {
  ROLE_REPOSITORY,
  type RoleRepository,
} from '../../domain/repositories/role.repository';

import { Role } from '../../domain/entities/role.entity';
import { ConflictError } from '../../../../shared/application/errors/conflict.error';
import {
  ID_GENERATOR,
  type IdGenerator,
} from '../../../auth/application/ports/id-generator.port';

@Injectable()
export class CreateRoleUseCase {
  constructor(
    @Inject(ROLE_REPOSITORY)
    private readonly roleRepository: RoleRepository,

    @Inject(ID_GENERATOR)
    private readonly idGenerator: IdGenerator,
  ) {}

  async execute(input: {
    code: string;
    name: string;
    description?: string;
  }): Promise<{ role: Role }> {
    const existing = await this.roleRepository.findByCode(input.code);

    if (existing) {
      throw new ConflictError('Role code already exists');
    }

    const role = Role.create({
      id: this.idGenerator.generate(),
      code: input.code,
      name: input.name,
      description: input.description,
      isSystem: false,
    });

    const savedRole = await this.roleRepository.save(role);

    return {
      role: savedRole,
    };
  }
}
