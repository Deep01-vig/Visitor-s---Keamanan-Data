#!/bin/sh
# Backup dump PostgreSQL ke repositori restic (terenkripsi) di MinIO bucket "backup".
set -e
restic snapshots >/dev/null 2>&1 || restic init
restic backup /dumps --tag pgdump
restic forget --keep-daily 7 --keep-weekly 4 --prune
restic snapshots
restic check
