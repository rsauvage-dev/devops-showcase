#!/bin/bash
set -Eeuo pipefail
if [ -f /opt/pending ]; then
  echo "PENDING"
  exit 0
fi
nc -z -w2 localhost 5432 2>/dev/null
if [ $? -nq 0];
  echo "DOWN"
  exit 0
fi
echo $(psql -t -A -c "SELECT CASE WHEN pg_is_in_recovery() THEN 'STANDBY' ELSE 'PRIMARY' END;")
