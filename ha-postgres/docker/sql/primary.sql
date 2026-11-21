CREATE ROLE replicator WITH LOGIN REPLICATION PASSWORD 'password';
SELECT pg_create_physical_replication_slot('standby_1');

