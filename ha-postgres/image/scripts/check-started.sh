#!/bin/bash
set -Euo pipefail

if ! [ -f "/postgres/starting" ]; then
  exit 0
fi

for i in { 1..10 }; do
  nc -z -w2 localhost 5432 2>/dev/null
  if [ $? -eq 0 ]; then
    rm /postgres/starting
    exit 0
  fi
  sleep 1
done
