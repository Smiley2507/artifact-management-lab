# FinCorp — The "Immutable and Indestructible" Pipeline

A secure, auditable software supply chain and a tested cross-region disaster-recovery plan for FinCorp, built on AWS with Terraform and GitHub Actions.

| Objective | How it is met |
|---|---|
| Builds never pull directly from public registries | AWS CodeArtifact `pypi-store` proxies and caches PyPI; it is the only package index the build uses |
| Artifacts are immutable | ECR repository with `IMMUTABLE` tags; every image is tagged with its git commit SHA |
| Vulnerable code never ships | Two vulnerability gates (Trivy before push, ECR scan-on-push after) fail the build on any High/Critical finding |
| Database survives a region loss | AWS Backup takes daily recovery points in us-east-1 and copies them to a locked vault in us-west-2 |
| RTO ≤ 30 minutes | Landing zone in us-west-2 is pre-provisioned; a single script restores, re-secures and verifies the DB, timing itself against the RTO |

Terms used throughout (artifact, recovery point, DR region, restore …) are defined in [CONTEXT.md](CONTEXT.md).

---

## Contents

1. [Architecture](#architecture)
2. [Repository layout](#repository-layout)
3. [Security controls](#security-controls)
4. [Prerequisites](#prerequisites)
5. [Deployment](#deployment)
6. [Part 1 — Artifact pipeline](#part-1--artifact-pipeline)
7. [Part 2 — Disaster recovery drill](#part-2--disaster-recovery-drill)
8. [Teardown](#teardown)
9. [Design decisions](#design-decisions)
10. [Limitations and next steps](#limitations-and-next-steps)

---

## Architecture

![Architecture](docs/diagrams/architecture.png)

> Source: [docs/diagrams/architecture.drawio](docs/diagrams/architecture.drawio) (open in [draw.io](https://app.diagrams.net) and export to PNG next to it).

**Supply chain (us-east-1, stack `pipeline`)**
- **GitHub Actions** authenticates to AWS with **OIDC**. The IAM role trusts only `refs/heads/main` of this repository, so no AWS keys are stored in GitHub.
- **CodeArtifact** domain `fincorp`, repository `pypi-store`, external connection `public:pypi`. The first request for a package fetches it from PyPI and caches it. Later builds are served from the cache.
- **ECR** repository `fincorp-api`: tag immutability on, scan on push, KMS encryption, and a lifecycle policy.

**Disaster recovery (stack `dr`)**
- **us-east-1 (primary region):** private-only VPC, PostgreSQL 16 on RDS (KMS-encrypted, deletion protection on, master password managed in Secrets Manager), and an SSM-only bastion for data checks.
- **AWS Backup:** a daily plan (05:00 UTC) selects resources tagged `Backup=daily-cross-region`. It stores recovery points in vault `fincorp-primary` (kept 7 days) and copies each one to vault `fincorp-dr` in us-west-2 (kept 14 days). Both vaults use their own customer-managed KMS key and Vault Lock.
- **us-west-2 (DR region):** a pre-provisioned landing zone (VPC, DB subnet group, security group, bastion). After a region failure, the restore only has to create the database.

## Repository layout

```
app/                         Flask service, pinned requirements, hardened Dockerfile
.github/workflows/build.yml  build → scan → push → scan pipeline
.github/dependabot.yml       keeps pip pins, base image digest, action SHAs, providers current
terraform/
  bootstrap/                 S3 bucket for remote state (local state, run once)
  modules/
    codeartifact/            domain + upstream-proxy repository (KMS)
    ecr/                     immutable, scanned, encrypted repository + lifecycle
    github-oidc/             OIDC provider + least-privilege CI role
    rds/                     PostgreSQL instance, or landing zone only (create_instance = false)
    backup-vault/            KMS-encrypted vault with Vault Lock
    backup-plan/             daily rule + cross-region copy, tag-based selection, service role
    bastion/                 SSM-only EC2 + VPC endpoints (no NAT, no SSH)
  stacks/
    pipeline/                CodeArtifact + ECR + CI role
    dr/                      VPCs, RDS, vaults, backup plan, bastions in both regions
scripts/                     DR drill: seed, backup-now, simulate-failure, restore
docs/adr/                    architecture decision records
docs/diagrams/               draw.io sources
```

## Security controls

| Area | Control |
|---|---|
| Identity | GitHub OIDC with short-lived credentials. The role is limited to the `main` branch, read access to one CodeArtifact repository and push access to one ECR repository |
| Dependencies | Every package, including transitive ones, is pinned in `requirements.txt` and resolved only through CodeArtifact |
| Secrets in builds | The CodeArtifact token lives 15 minutes, is masked in logs, and reaches the build as a BuildKit secret mount, so it never lands in an image layer |
| Base image | Chainguard Python (Wolfi), pinned by digest: no shell or package manager at runtime, non-root by default, 0 known High/Critical CVEs at authoring time |
| Image | Multi-stage build; the runtime stage holds only the virtualenv and `app.py`; it includes a healthcheck |
| Vulnerability gates | Trivy runs before push, so vulnerable images never reach ECR. The ECR scan-on-push gate runs after push and is the AWS-native audit record |
| Traceability | Images are tagged with the commit SHA (no `latest`). Each run uploads a CycloneDX SBOM and writes the image digest to the job summary |
| Workflow hardening | Actions pinned to commit SHAs, minimal `permissions`, `persist-credentials: false`, Dependabot updates |
| Encryption | Customer-managed KMS keys with rotation for CodeArtifact, ECR, RDS and both backup vaults. TLS is enforced on the state bucket and on PostgreSQL (`sslmode=require`) |
| Network | Private subnets only, no NAT and no internet gateway. RDS accepts traffic only from the bastion security group. The bastion has no inbound rules and egress only to VPC endpoints and S3 |
| Backups | Vault Lock (governance mode) blocks early deletion of recovery points. RDS has deletion protection |
| State | Remote state in S3: versioned, KMS-encrypted, public access blocked, TLS-only, native S3 locking (`use_lockfile`) |

## Prerequisites

- AWS account with admin-level credentials for the deploying user
- Terraform ≥ 1.10, AWS CLI v2, `jq`, Docker with Buildx
- A GitHub repository containing this code

## Deployment

### 1. Remote state bucket (once)

```bash
terraform -chdir=terraform/bootstrap init
terraform -chdir=terraform/bootstrap apply
export TF_STATE_BUCKET=$(terraform -chdir=terraform/bootstrap output -raw state_bucket)
```

### 2. Pipeline stack

```bash
cp terraform/stacks/pipeline/terraform.tfvars.example terraform/stacks/pipeline/terraform.tfvars
# set github_repository = "<owner>/<repo>"; set create_oidc_provider = false if the account already has one
terraform -chdir=terraform/stacks/pipeline init -backend-config="bucket=$TF_STATE_BUCKET"
terraform -chdir=terraform/stacks/pipeline apply
terraform -chdir=terraform/stacks/pipeline output github_variables
```

### 3. GitHub repository variables

Under **Settings → Secrets and variables → Actions → Variables**, create one variable for each key in `github_variables`. None of them are secrets.

| Variable | Example |
|---|---|
| `AWS_REGION` | `us-east-1` |
| `AWS_ROLE_ARN` | `arn:aws:iam::123456789012:role/fincorp-github-actions` |
| `ECR_REPOSITORY` | `fincorp-api` |
| `CODEARTIFACT_DOMAIN` | `fincorp` |
| `CODEARTIFACT_OWNER` | `123456789012` |
| `CODEARTIFACT_REPOSITORY` | `pypi-store` |

### 4. DR stack

```bash
terraform -chdir=terraform/stacks/dr init -backend-config="bucket=$TF_STATE_BUCKET"
terraform -chdir=terraform/stacks/dr apply
```

The RDS instance takes about 10 minutes to create. The bastions install `psql` on first boot.

---

## Part 1 — Artifact pipeline

![Pipeline stages](docs/diagrams/pipeline.png)

> Source: [docs/diagrams/pipeline.drawio](docs/diagrams/pipeline.drawio)

| # | Stage | Purpose |
|---|---|---|
| 1 | Trigger | Push to `main` touching `app/**` or the workflow, or a manual dispatch |
| 2 | Assume role | OIDC → `fincorp-github-actions`, 1-hour session |
| 3 | CodeArtifact token | 15-minute token, masked, turned into the pip index URL |
| 4 | Build | `docker buildx` resolves every dependency through CodeArtifact via a secret mount |
| 5 | SBOM | CycloneDX SBOM uploaded as artifact `sbom-<sha>` (produced even if the gate fails) |
| 6 | **Trivy gate** | Fails on any HIGH/CRITICAL, fixed or not. A failing image is never pushed |
| 7 | Push | `fincorp-api:<git-sha>`; the tag can never be overwritten |
| 8 | **ECR gate** | Waits for scan-on-push and fails if ECR reports any HIGH/CRITICAL |
| 9 | Summary | Image URI, digest and gate results in the run summary |

### Walkthrough

**a. Green build.** Push to `main` and the run publishes `fincorp-api:<sha>`. Check:
```bash
aws ecr describe-images --repository-name fincorp-api \
  --query 'imageDetails[].{tag:imageTags[0],digest:imageDigest,scan:imageScanStatus.status}'
aws ecr describe-repositories --repository-names fincorp-api \
  --query 'repositories[0].{mutability:imageTagMutability,scanOnPush:imageScanningConfiguration.scanOnPush}'
```

**b. CodeArtifact is the proxy.** The packages the build used are now cached in the domain:
```bash
aws codeartifact list-packages --domain fincorp --repository pypi-store --format pypi \
  --query 'packages[].package'
```

**c. Tag immutability.** Try to overwrite a published tag:
```bash
docker tag busybox <account>.dkr.ecr.us-east-1.amazonaws.com/fincorp-api:<existing-sha>
docker push <account>.dkr.ecr.us-east-1.amazonaws.com/fincorp-api:<existing-sha>
# → tag invalid: The image tag '<sha>' already exists ... cannot be overwritten because the repository is immutable.
```

**d. The gate fails the build.** Add a dependency with known High-severity CVEs (e.g. CVE-2018-18074) and push:
```bash
echo "requests==2.19.1" >> app/requirements.txt
git commit -am "demo: introduce vulnerable dependency" && git push
```
The run turns red at **Vulnerability gate (pre-push, Trivy)** and the image never reaches ECR. Revert:
```bash
git revert --no-edit HEAD && git push
```

---

## Part 2 — Disaster recovery drill

The drill uses four scripts. Each one reads its inputs from `terraform output` of the `dr` stack. All database access runs through SSM Run Command on the bastions; nothing is exposed to the internet.

```mermaid
sequenceDiagram
    participant Op as Operator
    participant E as us-east-1
    participant W as us-west-2
    Op->>E: dr-seed.sh (write transactions)
    Op->>E: dr-backup-now.sh (backup job)
    E->>W: copy job → vault fincorp-dr
    Op->>E: dr-simulate-failure.sh (delete primary DB)
    Note over E: Region failure (RTO clock starts)
    Op->>W: dr-restore.sh (restore job)
    W-->>Op: rows verified, elapsed time vs 30 min
```

| Step | Command | What happens |
|---|---|---|
| 1. Seed | `scripts/dr-seed.sh` | Creates a `transactions` table with 3 rows and prints the row count and balance |
| 2. Back up | `scripts/dr-backup-now.sh` | On-demand backup to `fincorp-primary`, then a copy to `fincorp-dr` |
| 3. Fail | `scripts/dr-simulate-failure.sh` | Asks you to type the DB identifier, disables deletion protection, deletes the DB without a final snapshot and removes its automated backups. Records the failure time |
| 4. Restore | `scripts/dr-restore.sh` | Picks the latest completed recovery point in `fincorp-dr`, restores it into the landing zone, creates a new master secret in us-west-2, re-runs the row count and prints the time since the failure |

Step 2 exists so the demo does not wait for the 05:00 UTC schedule. On-demand backup jobs skip the plan's copy rule, so the script starts the copy itself. The daily plan is the production control. Show it with:

```bash
aws backup list-backup-plans --query 'BackupPlansList[].BackupPlanName'
aws backup list-copy-jobs --by-destination-vault-arn "$(terraform -chdir=terraform/stacks/dr output -raw dr_vault_arn)"
```

**Success criteria:** the row count and balance after the restore match the seed output, and the script ends with `Recovered in XmYs (RTO target: 30m)`. The script exits non-zero if the RTO is exceeded.

| Metric | Target | Notes |
|---|---|---|
| RTO | 30 min | A 20 GiB `db.t4g.micro` restore usually takes 10–20 min, leaving room for verification |
| RPO | 24 h | Set by the daily schedule; shorten the cron to tighten it |

> After a real failover, import the restored instance into Terraform before managing it as code again ([ADR 0002](docs/adr/0002-restore-outside-terraform.md)).

---

## Teardown

Order matters: guards, then the restored DB, then the stacks.

```bash
# 1. Lift deletion protection and vault guards (Vault Lock is governance mode, so it can be removed)
terraform -chdir=terraform/stacks/dr apply -var teardown_mode=true

# 2. Delete the DB created by the restore (it is not in Terraform state)
aws rds modify-db-instance --region us-west-2 --db-instance-identifier fincorp-db --no-deletion-protection --apply-immediately
aws rds delete-db-instance --region us-west-2 --db-instance-identifier fincorp-db --skip-final-snapshot --delete-automated-backups

# 3. Destroy the stacks
terraform -chdir=terraform/stacks/dr destroy -var teardown_mode=true
terraform -chdir=terraform/stacks/pipeline destroy -var ecr_force_delete=true

# 4. Empty and remove the state bucket
aws s3 rm "s3://$TF_STATE_BUCKET" --recursive   # versioned bucket: also delete old versions in the console
terraform -chdir=terraform/bootstrap destroy
```

**Running cost (approx., us-east-1/us-west-2 prices).** The VPC interface endpoints (4 per region × 2 AZs) cost about $0.16/h and are the largest item. RDS `db.t4g.micro` costs about $0.016/h, the two `t4g.nano` bastions about $0.008/h, and KMS keys $1/month each. Tear the environment down after the walkthrough.

## Design decisions

| ADR | Decision |
|---|---|
| [0001](docs/adr/0001-two-terraform-stacks.md) | Separate `pipeline` and `dr` stacks so the DR drill can never affect the supply chain |
| [0002](docs/adr/0002-restore-outside-terraform.md) | The restore is a scripted incident action, not Terraform state |
| [0003](docs/adr/0003-pre-push-vuln-gate.md) | Scan before pushing, because ECR tags are immutable |

Other choices:
- **Basic ECR scanning rather than Enhanced (Inspector).** It is free, works in restricted accounts, and covers Wolfi/Chainguard images.
- **Vault Lock in governance mode.** Compliance mode would make lab recovery points undeletable until they expire.
- **Bastion with SSM instead of a public endpoint or VPN.** No inbound ports, and every session is logged by Systems Manager.

## Limitations and next steps

- **Not yet run in AWS.** The Terraform passes `fmt`/`validate`/`tflint`, the workflow passes `actionlint`, the scripts pass `shellcheck`, and the image builds and passes Trivy locally. The first sandbox run should confirm the `start-restore-job` metadata keys for RDS.
- Image signing (cosign / AWS Signer) and admission control would extend provenance from build to deploy.
- Point-in-time restores in the DR region would need cross-region automated-backup replication in addition to AWS Backup copies.
- A PR workflow (build and scan only, using a read-only role) would catch vulnerabilities before they merge.
