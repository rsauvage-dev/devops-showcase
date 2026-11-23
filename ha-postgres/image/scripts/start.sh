#!/bin/bash
set -Eeuo pipefail

while ! [ -f "/etc/ha-postgres/$HOSTNAME" ]; do
  echo "Waiting 10 more seconds for /etc/ha-postgres/$HOSTNAME file to be present..."
  sleep 10
done

ROLE=$(cat /etc/ha-postgres/$HOSTNAME)

if [ $ROLE == "PRIMARY" ]; then
  /usr/lib/postgresql/17/bin/initdb -D /postgres/data
  /usr/lib/postgresql/17/bin/pg_ctl -D /postgres/data -w start
  /usr/lib/postgresql/17/bin/psql -v ON_ERROR_STOP=1 -d postgres -f /opt/install/sql/primary.sql
  /usr/lib/postgresql/17/bin/pg_ctl -D /postgres/data -m fast -w stop
  cp /opt/install/conf/pg_hba.conf.primary /postgres/conf/pg_hba.conf
  cp /opt/install/conf/postgresql.conf.primary /postgres/conf/postgresql.conf
else
  PRIMARY_HOST=$(cat /etc/ha-postgres/primary)
  PGPASSWORD='password' pg_basebackup \
          -h "$PRIMARY_HOST" \
          -p 5432 \
          -U replicator \
          -D /postgres/data \
          -Fp -Xs -P -R
  cp /opt/install/conf/pg_hba.conf.standby /postgres/conf/pg_hba.conf
  cp /opt/install/conf/postgresql.conf.standby /postgres/conf/postgresql.conf
  echo "primary_slot_name = '${HOSTNAME//-/_}'" >> /postgres/data/postgresql.auto.conf
fi
rm /postgres/pending
exec /usr/lib/postgresql/17/bin/postgres -D /postgres/data -c config_file=/postgres/conf/postgresql.conf
