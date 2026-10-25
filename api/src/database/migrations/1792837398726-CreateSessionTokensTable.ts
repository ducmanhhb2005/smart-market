import { MigrationInterface, QueryRunner } from 'typeorm';

export class CreateSessionTokensTable1792837398726 implements MigrationInterface {
  name = 'CreateSessionTokensTable1792837398726';

  public async up(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query(`
      CREATE TABLE "session_tokens" (
        "id" uuid NOT NULL DEFAULT uuid_generate_v4(),
        "session_id" uuid NOT NULL,
        "token_hash" varchar(128) NOT NULL,
        "type" varchar(32) NOT NULL,
        "expires_at" TIMESTAMPTZ NOT NULL,
        "issued_at" TIMESTAMPTZ NOT NULL DEFAULT now(),
        "revoked_at" TIMESTAMPTZ,
        "replaced_by_token_id" uuid,
        "reuse_detected_at" TIMESTAMPTZ,
        "created_at" TIMESTAMPTZ NOT NULL DEFAULT now(),
        "updated_at" TIMESTAMPTZ NOT NULL DEFAULT now(),
        "deleted_at" TIMESTAMPTZ,

        CONSTRAINT "PK_session_tokens_id"
          PRIMARY KEY ("id"),

        CONSTRAINT "FK_session_tokens_session"
          FOREIGN KEY ("session_id")
          REFERENCES "sessions"("id")
          ON DELETE CASCADE,

        CONSTRAINT "FK_session_tokens_replaced_by"
          FOREIGN KEY ("replaced_by_token_id")
          REFERENCES "session_tokens"("id")
          ON DELETE SET NULL
      )
    `);

    await queryRunner.query(`
      CREATE UNIQUE INDEX "UQ_session_tokens_token_hash"
      ON "session_tokens" ("token_hash")
    `);

    await queryRunner.query(`
      CREATE INDEX "IDX_session_tokens_session_id"
      ON "session_tokens" ("session_id")
    `);

    await queryRunner.query(`
      CREATE INDEX "IDX_session_tokens_expires_at"
      ON "session_tokens" ("expires_at")
    `);

    await queryRunner.query(`
      CREATE INDEX "IDX_session_tokens_revoked_at"
      ON "session_tokens" ("revoked_at")
    `);
  }

  public async down(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query(`
      DROP INDEX "IDX_session_tokens_revoked_at"
    `);

    await queryRunner.query(`
      DROP INDEX "IDX_session_tokens_expires_at"
    `);

    await queryRunner.query(`
      DROP INDEX "IDX_session_tokens_session_id"
    `);

    await queryRunner.query(`
      DROP INDEX "UQ_session_tokens_token_hash"
    `);

    await queryRunner.query(`
      DROP TABLE "session_tokens"
    `);
  }
}
