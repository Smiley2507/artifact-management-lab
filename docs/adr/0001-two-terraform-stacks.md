# Separate Terraform stacks for the supply chain and disaster recovery

Infrastructure is split into two root stacks (`pipeline` and `dr`) with independent state, sharing local modules. The DR drill deliberately destroys and restores the database outside Terraform, which leaves the `dr` state drifted; isolating it guarantees that drift, a `destroy`, or a failed apply there can never touch the artifact supply chain (CodeArtifact, ECR, CI role).
