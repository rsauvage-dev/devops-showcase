#!/bin/bash
set -Eeuo pipefail

touch /postgres/promoting
psql -U postgres -c "SELECT pg_promote();"
rm /postgres/promoting