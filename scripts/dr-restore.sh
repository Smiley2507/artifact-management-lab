#!/usr/bin/env bash
# Restores the latest cross-region copy into the DR region and verifies the data.
# shellcheck source=scripts/lib.sh
source "$(dirname "$0")/lib.sh"

RTO_SECONDS=1800
started_at=$(cat "$DRILL_MARKER" 2>/dev/null || date -u +%s)
region=$(tf_out dr_region)
db=$(tf_out primary_db_identifier)

# shellcheck disable=SC2016  # backticks are JMESPath literals
recovery_point=$(aws backup list-recovery-points-by-backup-vault --region "$region" \
  --backup-vault-name "$(tf_out dr_vault_name)" --by-resource-type RDS \
  --query 'reverse(sort_by(RecoveryPoints[?Status==`COMPLETED`], &CreationDate))[0].RecoveryPointArn' \
  --output text)
[[ $recovery_point != None ]] || { log "No completed recovery point in $(tf_out dr_vault_name)"; exit 1; }
log "Restoring $recovery_point"

metadata=$(jq -n \
  --arg id "$db" \
  --arg subnet_group "$(tf_out dr_db_subnet_group_name)" \
  --arg sg "$(tf_out dr_db_security_group_id)" \
  '{
    DBInstanceIdentifier: $id,
    DBInstanceClass: "db.t4g.micro",
    Engine: "postgres",
    DBSubnetGroupName: $subnet_group,
    VpcSecurityGroupIds: ([$sg] | tojson),
    MultiAZ: "false",
    PubliclyAccessible: "false",
    CopyTagsToSnapshot: "true",
    DeletionProtection: "true"
  }')

restore_job=$(aws backup start-restore-job --region "$region" \
  --recovery-point-arn "$recovery_point" \
  --iam-role-arn "$(tf_out backup_role_arn)" \
  --resource-type RDS \
  --metadata "$metadata" \
  --query RestoreJobId --output text)
wait_backup_job "$region" restore "$restore_job"
aws rds wait db-instance-available --region "$region" --db-instance-identifier "$db"

# The primary's managed secret was lost with the primary region; rotate the master password into a DR-region secret.
log "Creating a Secrets Manager master secret in $region"
aws rds modify-db-instance --region "$region" --db-instance-identifier "$db" \
  --manage-master-user-password --apply-immediately >/dev/null
sleep 30
aws rds wait db-instance-available --region "$region" --db-instance-identifier "$db"

log "Verifying restored data"
run_sql "$region" "$(tf_out dr_bastion_id)" "$db" \
  "SELECT count(*) AS rows, sum(amount) AS balance FROM transactions;"

elapsed=$(($(date -u +%s) - started_at))
log "Recovered in $((elapsed / 60))m $((elapsed % 60))s (RTO target: $((RTO_SECONDS / 60))m)"
rm -f "$DRILL_MARKER"
((elapsed <= RTO_SECONDS)) || { log "RTO exceeded"; exit 1; }
