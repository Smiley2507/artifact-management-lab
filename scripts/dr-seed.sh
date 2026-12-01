#!/usr/bin/env bash
# Writes sample financial records to the primary database so the restore can be verified.
# shellcheck source=scripts/lib.sh
source "$(dirname "$0")/lib.sh"

log "Seeding $(tf_out primary_db_identifier) in $(tf_out primary_region)"
run_sql "$(tf_out primary_region)" "$(tf_out primary_bastion_id)" "$(tf_out primary_db_identifier)" "
CREATE TABLE IF NOT EXISTS transactions (
  id         bigserial PRIMARY KEY,
  account    text           NOT NULL,
  amount     numeric(12, 2) NOT NULL,
  created_at timestamptz    NOT NULL DEFAULT now()
);
INSERT INTO transactions (account, amount) VALUES
  ('ACC-1001', 2500.00), ('ACC-1002', -320.75), ('ACC-1003', 10000.00);
SELECT count(*) AS rows, sum(amount) AS balance FROM transactions;
"
