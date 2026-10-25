import { MigrationInterface, QueryRunner } from 'typeorm';

export class CreateAuthorizationTables1792832912654 implements MigrationInterface {
  name = 'CreateAuthorizationTables1792832912654';

  public async up(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query(`
      CREATE TABLE "roles" (
        "id" uuid NOT NULL,
        "code" varchar(100) NOT NULL,
        "name" varchar(150) NOT NULL,
        "description" text,
        "is_system" boolean NOT NULL DEFAULT false,
        "created_at" TIMESTAMPTZ NOT NULL DEFAULT now(),
        "updated_at" TIMESTAMPTZ NOT NULL DEFAULT now(),
        CONSTRAINT "PK_roles_id" PRIMARY KEY ("id"),
        CONSTRAINT "UQ_roles_code" UNIQUE ("code")
      )
    `);

    await queryRunner.query(`
      CREATE TABLE "permissions" (
        "id" uuid NOT NULL,
        "code" varchar(150) NOT NULL,
        "resource" varchar(100) NOT NULL,
        "action" varchar(100) NOT NULL,
        "description" text,
        "created_at" TIMESTAMPTZ NOT NULL DEFAULT now(),
        "updated_at" TIMESTAMPTZ NOT NULL DEFAULT now(),
        CONSTRAINT "PK_permissions_id" PRIMARY KEY ("id"),
        CONSTRAINT "UQ_permissions_code" UNIQUE ("code")
      )
    `);

    await queryRunner.query(`
      CREATE TABLE "user_roles" (
        "user_id" uuid NOT NULL,
        "role_id" uuid NOT NULL,
        "created_at" TIMESTAMPTZ NOT NULL DEFAULT now(),
        CONSTRAINT "PK_user_roles" PRIMARY KEY ("user_id", "role_id"),
        CONSTRAINT "FK_user_roles_user"
          FOREIGN KEY ("user_id")
          REFERENCES "users"("id")
          ON DELETE CASCADE,
        CONSTRAINT "FK_user_roles_role"
          FOREIGN KEY ("role_id")
          REFERENCES "roles"("id")
          ON DELETE CASCADE
      )
    `);

    await queryRunner.query(`
      CREATE TABLE "role_permissions" (
        "role_id" uuid NOT NULL,
        "permission_id" uuid NOT NULL,
        "created_at" TIMESTAMPTZ NOT NULL DEFAULT now(),
        CONSTRAINT "PK_role_permissions"
          PRIMARY KEY ("role_id", "permission_id"),
        CONSTRAINT "FK_role_permissions_role"
          FOREIGN KEY ("role_id")
          REFERENCES "roles"("id")
          ON DELETE CASCADE,
        CONSTRAINT "FK_role_permissions_permission"
          FOREIGN KEY ("permission_id")
          REFERENCES "permissions"("id")
          ON DELETE CASCADE
      )
    `);

    await queryRunner.query(`
      CREATE INDEX "IDX_user_roles_role_id"
      ON "user_roles" ("role_id")
    `);

    await queryRunner.query(`
      CREATE INDEX "IDX_role_permissions_permission_id"
      ON "role_permissions" ("permission_id")
    `);

    await queryRunner.query(`
      CREATE INDEX "IDX_permissions_resource_action"
      ON "permissions" ("resource", "action")
    `);
  }

  public async down(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query(`
      DROP INDEX "IDX_permissions_resource_action"
    `);

    await queryRunner.query(`
      DROP INDEX "IDX_role_permissions_permission_id"
    `);

    await queryRunner.query(`
      DROP INDEX "IDX_user_roles_role_id"
    `);

    await queryRunner.query(`
      DROP TABLE "role_permissions"
    `);

    await queryRunner.query(`
      DROP TABLE "user_roles"
    `);

    await queryRunner.query(`
      DROP TABLE "permissions"
    `);

    await queryRunner.query(`
      DROP TABLE "roles"
    `);
  }
}
