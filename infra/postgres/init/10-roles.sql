-- Chỉ chạy một lần trên volume mới của Moment.
\set ON_ERROR_STOP on
\getenv app_user MOMENT_DB_USER
\getenv migration_user MOMENT_MIGRATION_USER
\getenv db POSTGRES_DB
\set app_password `cat /run/secrets/app_password`
\set migration_password `cat /run/secrets/migration_password`
BEGIN;
CREATE ROLE :"app_user" LOGIN PASSWORD :'app_password'
  NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOREPLICATION NOBYPASSRLS;
CREATE ROLE :"migration_user" LOGIN PASSWORD :'migration_password'
  NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOREPLICATION NOBYPASSRLS;
REVOKE ALL ON DATABASE :"db" FROM PUBLIC;
REVOKE CONNECT ON DATABASE postgres, template1 FROM PUBLIC;
REVOKE ALL ON SCHEMA public FROM PUBLIC;
GRANT CONNECT ON DATABASE :"db" TO :"app_user", :"migration_user";
GRANT USAGE ON SCHEMA public TO :"app_user";
GRANT USAGE, CREATE ON SCHEMA public TO :"migration_user";
-- Dấu nhận biết được tạo một lần để kiểm tra persistence, không có bảng thử.
SELECT format('COMMENT ON ROLE %I IS %L', :'app_user', 'Moment runtime ' || gen_random_uuid())
\gexec
COMMIT;
