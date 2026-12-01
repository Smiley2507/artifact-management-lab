variable "project" {
  description = "Name prefix for all resources."
  type        = string
  default     = "fincorp"
}

variable "region" {
  description = "Region hosting the artifact pipeline."
  type        = string
  default     = "us-east-1"
}

variable "github_repository" {
  description = "GitHub repository (owner/name) whose main branch may publish images."
  type        = string
}

variable "create_oidc_provider" {
  description = "Create the GitHub OIDC provider; set false if the account already has one."
  type        = bool
  default     = true
}

variable "ecr_force_delete" {
  description = "Allow terraform destroy to remove the ECR repository with images in it."
  type        = bool
  default     = false
}
