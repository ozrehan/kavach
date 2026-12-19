BEGIN;

--
-- ACTION DROP TABLE
--
DROP TABLE "scan_record" CASCADE;

--
-- ACTION DROP TABLE
--
DROP TABLE "reminder" CASCADE;

--
-- ACTION DROP TABLE
--
DROP TABLE "family_alert" CASCADE;


--
-- MIGRATION VERSION FOR kavach
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('kavach', '20261219183834382', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261219183834382', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20261016112037532', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261016112037532', "timestamp" = now();


COMMIT;
