#!/bin/bash
set -Eeuo pipefail

cp /opt/install/conf/pg_hba.conf /postgres/conf/pg_hba.conf

if [ $MODE == 'primary' ]; then
  echo "Primary!"
  # TODO quelque part : création du user et de la base
  /usr/lib/postgresql/19/bin/initdb -D /postgres/data
  /usr/lib/postgresql/19/bin/pg_ctl -D /postgres/data -w start
  /usr/lib/postgresql/19/bin/psql -v ON_ERROR_STOP=1 -d postgres -f /opt/install/sql/primary.sql
  /usr/lib/postgresql/19/bin/pg_ctl -D /postgres/data -m fast -w stop
  cp /opt/install/conf/postgresql.conf.primary /postgres/conf/postgresql.conf
else
  echo "Standby!"
  PGPASSWORD='password' pg_basebackup \
          -h postgres-primary \
          -p 5432 \
          -U replicator \
          -D /postgres/data \
          -Fp -Xs -P -R
  cp /opt/install/conf/postgresql.conf.standby /postgres/conf/postgresql.conf
  echo "primary_slot_name = 'standby_1'" >> /postgres/data/postgresql.auto.conf
fi
exec /usr/lib/postgresql/19/bin/postgres -D /postgres/data -c config_file /postgres/conf/postgresql.conf
