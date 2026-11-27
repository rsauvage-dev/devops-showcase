#!/bin/bash
set -Eeuo pipefail

touch /postgres/promoting
psql -c "SELECT pg_promote();"
rm /postgres/promoting