ALTER SYSTEM SET wal_level = 'replica';
ALTER SYSTEM SET max_wal_senders = 5;
ALTER SYSTEM SET max_replication_slots = 10;
ALTER SYSTEM SET wal_keep_size = '256MB';

CREATE ROLE replicator WITH LOGIN REPLICATION PASSWORD 'password';
SELECT pg_create_physical_replication_slot('standby_1');
SELECT pg_create_physical_replication_slot('standby_2');
SELECT pg_create_physical_replication_slot('standby_3');
SELECT pg_create_physical_replication_slot('standby_4');
