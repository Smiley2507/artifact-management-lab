# FinCorp Software Supply Chain & Disaster Recovery

How FinCorp produces trusted, unchangeable application artifacts and recovers its critical database in another region.

## Supply chain

**Artifact**:
The container image built from the application source and identified by its git commit SHA.
_Avoid_: Build, package, release

**Immutable artifact**:
An artifact whose tag can never be re-pointed to different content once published.
_Avoid_: Frozen image, locked tag

**Upstream proxy**:
The private package repository that fetches and caches public packages on FinCorp's behalf, so builds never talk to public registries directly.
_Avoid_: Mirror, cache, package registry

**Vulnerability gate**:
A check that stops an artifact from progressing when it contains High or Critical vulnerabilities.
_Avoid_: Security scan, quality gate

## Disaster recovery

**Primary region**:
The region where the critical database normally runs (us-east-1).
_Avoid_: Main region, source region

**DR region**:
The standby region where the database is restored after a region failure (us-west-2).
_Avoid_: Secondary region, backup region, failover region

**Recovery point**:
A point-in-time backup of the database held in a backup vault.
_Avoid_: Snapshot, backup (when meaning the stored copy)

**Cross-region copy**:
A recovery point duplicated from the primary region's vault into the DR region's vault.
_Avoid_: Replica, replication

**Region failure**:
The loss of the primary database, simulated by deleting it.
_Avoid_: Outage, disaster

**Restore**:
Creating a new database in the DR region from a cross-region copy.
_Avoid_: Failover, recovery, rollback

**RTO**:
The maximum time allowed between a region failure and a restored, usable database: 30 minutes.
_Avoid_: Recovery SLA, downtime budget

**Vault lock**:
A guard on a backup vault that prevents recovery points from being deleted before their retention ends.
_Avoid_: Backup protection, WORM
