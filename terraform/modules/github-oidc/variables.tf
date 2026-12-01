variable "role_name" {
  description = "Name of the IAM role assumed by GitHub Actions."
  type        = string
}

variable "github_repository" {
  description = "GitHub repository allowed to assume the role, as owner/name."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$", var.github_repository))
    error_message = "github_repository must look like owner/name."
  }
}

variable "branch" {
  description = "Only workflows running on this branch can assume the role."
  type        = string
  default     = "main"
}

variable "create_oidc_provider" {
  description = "Create the GitHub OIDC provider; set false if the account already has one."
  type        = bool
  default     = true
}

variable "ecr_repository_arn" {
  description = "ECR repository the role may push to."
  type        = string
}

variable "codeartifact_domain_arn" {
  description = "CodeArtifact domain the role may get tokens for."
  type        = string
}

variable "codeartifact_repository_arn" {
  description = "CodeArtifact repository the role may read from."
  type        = string
}
