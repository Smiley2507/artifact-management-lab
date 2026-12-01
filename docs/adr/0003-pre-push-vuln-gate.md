# Scan images before pushing them to an immutable registry

The pipeline runs Trivy against the locally built image and fails on High/Critical findings *before* pushing, then fails again if ECR's scan-on-push reports High/Critical findings. ECR tags are immutable, so a vulnerable image pushed first and scanned second would permanently occupy its commit-SHA tag; the pre-push gate keeps vulnerable artifacts out of the registry entirely, while the ECR gate satisfies the auditable, AWS-native scanning requirement.
