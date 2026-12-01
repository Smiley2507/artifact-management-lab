# shellcheck shell=bash
# Sourced by the dr-*.sh scripts.
# shellcheck disable=SC2034  # DRILL_MARKER is used by the sourcing scripts
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DRILL_MARKER="$ROOT_DIR/.dr-failure-at"
TF_OUTPUTS="$(terraform -chdir="$ROOT_DIR/terraform/stacks/dr" output -json)"

tf_out() {
  jq -er --arg k "$1" '.[$k].value' <<<"$TF_OUTPUTS"
}

log() {
  printf '[%s] %s\n' "$(date -u +%H:%M:%S)" "$*"
}

# Polls an AWS Backup job until it leaves the in-progress states; fails unless it COMPLETED.
wait_backup_job() {
  local region=$1 kind=$2 id=$3 state
  while true; do
    case $kind in
      backup) state=$(aws backup describe-backup-job --region "$region" --backup-job-id "$id" --query State --output text) ;;
      copy) state=$(aws backup describe-copy-job --region "$region" --copy-job-id "$id" --query CopyJob.State --output text) ;;
      restore) state=$(aws backup describe-restore-job --region "$region" --restore-job-id "$id" --query Status --output text) ;;
    esac
    case $state in
      COMPLETED) return 0 ;;
      CREATED | PENDING | RUNNING) log "$kind job $id: $state"; sleep 30 ;;
      *) log "$kind job $id ended in state $state"; return 1 ;;
    esac
  done
}

# Runs SQL on the database through the region's SSM bastion, using the RDS-managed master secret.
run_sql() {
  local region=$1 bastion=$2 db_identifier=$3 sql=$4 db host secret script params command_id
  db=$(aws rds describe-db-instances --region "$region" --db-instance-identifier "$db_identifier" \
    --query 'DBInstances[0].{host:Endpoint.Address,secret:MasterUserSecret.SecretArn,name:DBName}' --output json)
  host=$(jq -r .host <<<"$db")
  secret=$(jq -r .secret <<<"$db")
  script=$(cat <<SH
set -euo pipefail
creds=\$(aws secretsmanager get-secret-value --region $region --secret-id '$secret' --query SecretString --output text)
export PGUSER=\$(jq -r .username <<<"\$creds") PGPASSWORD=\$(jq -r .password <<<"\$creds")
echo '$(base64 -w0 <<<"$sql")' | base64 -d | psql "host=$host dbname=$(jq -r .name <<<"$db") sslmode=require" -v ON_ERROR_STOP=1
SH
)
  params=$(jq -n --arg c "$script" '{commands: [$c]}')
  command_id=$(aws ssm send-command --region "$region" --instance-ids "$bastion" \
    --document-name AWS-RunShellScript --parameters "$params" --query Command.CommandId --output text)
  aws ssm wait command-executed --region "$region" --command-id "$command_id" --instance-id "$bastion" || true
  aws ssm get-command-invocation --region "$region" --command-id "$command_id" --instance-id "$bastion" \
    --query '[Status,StandardOutputContent,StandardErrorContent]' --output text
  [[ $(aws ssm get-command-invocation --region "$region" --command-id "$command_id" --instance-id "$bastion" \
    --query Status --output text) == Success ]]
}
