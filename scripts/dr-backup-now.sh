#!/usr/bin/env bash
# On-demand backup + cross-region copy. On-demand jobs do not run the plan's copy rule, so the copy is started explicitly.
# shellcheck source=scripts/lib.sh
source "$(dirname "$0")/lib.sh"

primary_region=$(tf_out primary_region)
role_arn=$(tf_out backup_role_arn)

log "Starting backup of $(tf_out primary_db_identifier)"
backup_job=$(aws backup start-backup-job --region "$primary_region" \
  --backup-vault-name "$(tf_out primary_vault_name)" \
  --resource-arn "$(tf_out primary_db_arn)" \
  --iam-role-arn "$role_arn" \
  --lifecycle DeleteAfterDays=7 \
  --query BackupJobId --output text)
wait_backup_job "$primary_region" backup "$backup_job"

recovery_point=$(aws backup describe-backup-job --region "$primary_region" --backup-job-id "$backup_job" \
  --query RecoveryPointArn --output text)
log "Recovery point: $recovery_point"

log "Copying to $(tf_out dr_vault_arn)"
copy_job=$(aws backup start-copy-job --region "$primary_region" \
  --recovery-point-arn "$recovery_point" \
  --source-backup-vault-name "$(tf_out primary_vault_name)" \
  --destination-backup-vault-arn "$(tf_out dr_vault_arn)" \
  --iam-role-arn "$role_arn" \
  --lifecycle DeleteAfterDays=14 \
  --query CopyJobId --output text)
wait_backup_job "$primary_region" copy "$copy_job"

log "Cross-region copy available in $(tf_out dr_region)"
