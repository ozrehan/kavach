BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "reminder" (
    "id" bigserial PRIMARY KEY,
    "name" text NOT NULL,
    "timeText" text NOT NULL,
    "language" text NOT NULL,
    "createdAt" timestamp without time zone NOT NULL
);


--
-- MIGRATION VERSION FOR kavach
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('kavach', '20261219080305880', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261219080305880', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20261016112037532', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261016112037532', "timestamp" = now();


COMMIT;
