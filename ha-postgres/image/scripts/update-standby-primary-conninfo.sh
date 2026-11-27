#!/bin/bash
set -Eeuo pipefail

touch /postgres/updating-conninfo
psql -c "ALTER SYSTEM SET primary_conninfo = 'host=$(cat /etc/ha-postgres/primary | tr '-' '_') port=5432 user=replicator password=YOUR_PASSWORD'"
touch /postgres/starting
rm /postgres/updating-conninfo
bash /opt/install/scripts/check-started.sh&
psql -c "SELECT pg_reload_conf();"
