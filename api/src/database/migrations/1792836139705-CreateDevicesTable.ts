import { MigrationInterface, QueryRunner } from 'typeorm';

export class CreateDevicesTable1792836139705 implements MigrationInterface {
  name = 'CreateDevicesTable1792836139705';

  public async up(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query(`
      CREATE TABLE "devices" (
        "id" uuid NOT NULL DEFAULT uuid_generate_v4(),
        "user_id" uuid NOT NULL,
        "device_fingerprint" varchar(255),
        "device_type" varchar(32) NOT NULL,
        "platform" varchar(100),
        "platform_version" varchar(100),
        "app_version" varchar(100),
        "device_name" varchar(150),
        "model" varchar(150),
        "manufacturer" varchar(100),
        "browser" varchar(150),
        "ip_address" varchar(64),
        "country" varchar(10),
        "timezone" varchar(100),
        "trusted" boolean NOT NULL DEFAULT false,
        "status" varchar(32) NOT NULL,
        "last_seen_at" TIMESTAMPTZ,
        "created_at" TIMESTAMPTZ NOT NULL DEFAULT now(),
        "updated_at" TIMESTAMPTZ NOT NULL DEFAULT now(),
        "deleted_at" TIMESTAMPTZ,
        CONSTRAINT "PK_devices_id"
          PRIMARY KEY ("id"),
        CONSTRAINT "FK_devices_user"
          FOREIGN KEY ("user_id")
          REFERENCES "users"("id")
          ON DELETE CASCADE
      )
    `);

    await queryRunner.query(`
      CREATE INDEX "IDX_devices_user_id"
      ON "devices" ("user_id")
    `);

    await queryRunner.query(`
      CREATE INDEX "IDX_devices_status"
      ON "devices" ("status")
    `);

    await queryRunner.query(`
      CREATE INDEX "IDX_devices_last_seen_at"
      ON "devices" ("last_seen_at")
    `);

    await queryRunner.query(`
      CREATE UNIQUE INDEX "UQ_devices_user_fingerprint"
      ON "devices" ("user_id", "device_fingerprint")
      WHERE "device_fingerprint" IS NOT NULL
        AND "deleted_at" IS NULL
    `);
  }

  public async down(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query(`
      DROP INDEX "UQ_devices_user_fingerprint"
    `);

    await queryRunner.query(`
      DROP INDEX "IDX_devices_last_seen_at"
    `);

    await queryRunner.query(`
      DROP INDEX "IDX_devices_status"
    `);

    await queryRunner.query(`
      DROP INDEX "IDX_devices_user_id"
    `);

    await queryRunner.query(`
      DROP TABLE "devices"
    `);
  }
}
