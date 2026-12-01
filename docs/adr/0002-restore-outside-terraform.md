# The DR restore is a scripted incident action, not Terraform state

The restore in the DR region is performed by `scripts/dr-restore.sh` (AWS Backup `start-restore-job`), not by Terraform. A restore is an incident response with a 30-minute RTO, not desired state: it must work when the primary region (and the Terraform state's assumptions about it) is gone. Terraform only pre-provisions the landing zone in the DR region (VPC, subnet group, security group, vault) so the script's only job is to create the database.

## Consequences

After a real failover the restored instance must be imported into Terraform (or the `dr` stack re-pointed) before it is managed as code again.
