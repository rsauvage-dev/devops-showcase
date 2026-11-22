#!/bin/bash
set -Eeuo pipefail

psql -c "SELECT pg_promote();"