#!/bin/bash
set -Eeuo pipefail

if [ $MODE == 'primary' ]; then
  echo "Primary!"
  echo "host replication replicator 172.18.0.0/16 scram-sha-256" >> "$PGDATA/pg_hba.conf"
  SQL_FILE="/docker-entrypoint-initdb.d/sql/primary.sql"
else
  echo "Standby!"
  find "$PGDATA" -mindepth 1 -delete
  PGPASSWORD='password' pg_basebackup \
          -h postgres-primary \
          -p 5432 \
          -U replicator \
          -D "$PGDATA" \
          -Fp -Xs -P -R
  SQL_FILE="/docker-entrypoint-initdb.d/sql/standby.sql"
fi

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" -f "$SQL_FILE"