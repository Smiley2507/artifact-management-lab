#!/usr/bin/env bash
# Simulates a region failure by permanently deleting the primary database.
# shellcheck source=scripts/lib.sh
source "$(dirname "$0")/lib.sh"

region=$(tf_out primary_region)
db=$(tf_out primary_db_identifier)

read -rp "This permanently deletes $db in $region. Type the identifier to continue: " answer
[[ $answer == "$db" ]] || { echo "Aborted."; exit 1; }

log "Disabling deletion protection on $db"
aws rds modify-db-instance --region "$region" --db-instance-identifier "$db" \
  --no-deletion-protection --apply-immediately >/dev/null

log "Deleting $db (no final snapshot, automated backups removed)"
aws rds delete-db-instance --region "$region" --db-instance-identifier "$db" \
  --skip-final-snapshot --delete-automated-backups >/dev/null
date -u +%s >"$DRILL_MARKER"

aws rds wait db-instance-deleted --region "$region" --db-instance-identifier "$db"
log "Primary database deleted. Region failure simulated; run scripts/dr-restore.sh"
