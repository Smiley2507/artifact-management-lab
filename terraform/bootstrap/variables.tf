variable "project" {
  description = "Name prefix for all resources."
  type        = string
  default     = "fincorp"
}

variable "region" {
  description = "Region hosting the Terraform state bucket."
  type        = string
  default     = "us-east-1"
}
