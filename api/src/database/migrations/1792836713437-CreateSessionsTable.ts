import { MigrationInterface, QueryRunner } from 'typeorm';

export class CreateSessionsTable1792836713437 implements MigrationInterface {
  name = 'CreateSessionsTable1792836713437';

  public async up(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query(`
      CREATE TABLE "sessions" (
        "id" uuid NOT NULL DEFAULT uuid_generate_v4(),
        "user_id" uuid NOT NULL,
        "device_id" uuid NOT NULL,
        "status" varchar(32) NOT NULL,
        "ip_address" varchar(64),
        "user_agent" text,
        "country" varchar(10),
        "expires_at" TIMESTAMPTZ NOT NULL,
        "last_activity_at" TIMESTAMPTZ,
        "revoked_at" TIMESTAMPTZ,
        "revoke_reason" varchar(255),
        "created_at" TIMESTAMPTZ NOT NULL DEFAULT now(),
        "updated_at" TIMESTAMPTZ NOT NULL DEFAULT now(),
        "deleted_at" TIMESTAMPTZ,

        CONSTRAINT "PK_sessions_id"
          PRIMARY KEY ("id"),

        CONSTRAINT "FK_sessions_user"
          FOREIGN KEY ("user_id")
          REFERENCES "users"("id")
          ON DELETE CASCADE,

        CONSTRAINT "FK_sessions_device"
          FOREIGN KEY ("device_id")
          REFERENCES "devices"("id")
          ON DELETE CASCADE
      )
    `);

    await queryRunner.query(`
      CREATE INDEX "IDX_sessions_user_id"
      ON "sessions" ("user_id")
    `);

    await queryRunner.query(`
      CREATE INDEX "IDX_sessions_device_id"
      ON "sessions" ("device_id")
    `);

    await queryRunner.query(`
      CREATE INDEX "IDX_sessions_status"
      ON "sessions" ("status")
    `);

    await queryRunner.query(`
      CREATE INDEX "IDX_sessions_expires_at"
      ON "sessions" ("expires_at")
    `);

    await queryRunner.query(`
      CREATE INDEX "IDX_sessions_last_activity_at"
      ON "sessions" ("last_activity_at")
    `);
  }

  public async down(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query(`
      DROP INDEX "IDX_sessions_last_activity_at"
    `);

    await queryRunner.query(`
      DROP INDEX "IDX_sessions_expires_at"
    `);

    await queryRunner.query(`
      DROP INDEX "IDX_sessions_status"
    `);

    await queryRunner.query(`
      DROP INDEX "IDX_sessions_device_id"
    `);

    await queryRunner.query(`
      DROP INDEX "IDX_sessions_user_id"
    `);

    await queryRunner.query(`
      DROP TABLE "sessions"
    `);
  }
}
