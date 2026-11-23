#!/bin/bash
set -Eeuo pipefail

psql -c "ALTER SYSTEM SET primary_conninfo = 'host=$(cat cat /etc/ha-postgres/primary | tr '-' '_') port=5432 user=replicator password=YOUR_PASSWORD'"