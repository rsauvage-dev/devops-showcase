#!/bin/bash
set -Euo pipefail

if [ -f /postgres/promoting ]; then
  echo "PROMOTING"
  exit 0
fi
if [ -f /postgres/updating-conninfo ]; then
  echo "UPDATING_CONNINFO"
  exit 0
fi
if [ -f /postgres/pending ]; then
  echo "PENDING"
  exit 0
fi
if [ -f /postgres/starting ]; then
  echo "STARTING"
  exit 0
fi
nc -z -w2 localhost 5432 2>/dev/null
if [ $? -eq 0 ]; then
  echo $(PGPASSWORD=password psql -U user -d db -t -A -c "SELECT CASE WHEN pg_is_in_recovery() THEN 'STANDBY' ELSE 'PRIMARY' END")
  exit 0
fi
echo "DOWN"
exit 0
