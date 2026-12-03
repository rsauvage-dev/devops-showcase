#!/bin/bash
set -Euo pipefail

while ! [ -f "/etc/ha-postgres/$HOSTNAME" ]; do
  echo "Waiting 3 more seconds for /etc/ha-postgres/$HOSTNAME file to be present..."
  sleep 3
done

ROLE=$(cat /etc/ha-postgres/$HOSTNAME)

cp /opt/install/conf/pg_hba.conf /postgres/conf/pg_hba.conf
if [ $ROLE == "PRIMARY" ]; then
  touch /postgres/starting
  rm /postgres/pending
  /usr/lib/postgresql/17/bin/initdb -D /postgres/data
  /usr/lib/postgresql/17/bin/pg_ctl -D /postgres/data -w start
  /usr/lib/postgresql/17/bin/psql -v ON_ERROR_STOP=1 -d postgres -f /opt/install/sql/primary.sql
  if [[ -f "/opt/init.sql" ]]; then
      echo "Found /opt/init.sql script, running it."
      /usr/lib/postgresql/17/bin/psql -v ON_ERROR_STOP=1 -d postgres -f /opt/init.sql
  fi
  /usr/lib/postgresql/17/bin/pg_ctl -D /postgres/data -m fast -w stop
  cp /opt/install/conf/postgresql.conf.primary /postgres/conf/postgresql.conf
else
  nc -z -w2 $SERVICE 5432 2>/dev/null
  SERVICE_LISTENING=$?
  while [ $SERVICE_LISTENING -ne 0 ]; do
    echo "Waiting 3 more seconds for primary to listen..."
    sleep 3
    nc -z -w2 $SERVICE 5432 2>/dev/null
    SERVICE_LISTENING=$?
  done
  touch /postgres/starting
  rm /postgres/pending
  PGPASSWORD='password' pg_basebackup \
          -h "$SERVICE" \
          -p 5432 \
          -U replicator \
          -D /postgres/data \
          -Fp -Xs -P -R
  cp /opt/install/conf/postgresql.conf.standby /postgres/conf/postgresql.conf
fi
bash /opt/install/scripts/check-started.sh&
exec /usr/lib/postgresql/17/bin/postgres -D /postgres/data -c config_file=/postgres/conf/postgresql.conf
