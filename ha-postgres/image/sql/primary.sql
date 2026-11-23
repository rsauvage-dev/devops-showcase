CREATE ROLE replicator WITH LOGIN REPLICATION PASSWORD 'password';
SELECT pg_create_physical_replication_slot('ha_postgres_1');

CREATE USER "user" WITH PASSWORD 'password';
CREATE DATABASE db WITH OWNER "user";
