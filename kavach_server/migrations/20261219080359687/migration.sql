BEGIN;

--
-- ACTION ALTER TABLE
--
ALTER TABLE "family_alert" ADD COLUMN "locationText" text;

--
-- MIGRATION VERSION FOR kavach
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('kavach', '20261219080359687', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261219080359687', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20261016112037532', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261016112037532', "timestamp" = now();


COMMIT;
