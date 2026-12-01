variable "project" {
  description = "Name prefix for all resources."
  type        = string
  default     = "fincorp"
}

variable "primary_region" {
  description = "Region running the primary database."
  type        = string
  default     = "us-east-1"
}

variable "dr_region" {
  description = "Region receiving backup copies and hosting the restore."
  type        = string
  default     = "us-west-2"

  validation {
    condition     = var.dr_region != var.primary_region
    error_message = "dr_region must differ from primary_region."
  }
}

variable "primary_vpc_cidr" {
  description = "CIDR of the primary region VPC."
  type        = string
  default     = "10.10.0.0/16"
}

variable "dr_vpc_cidr" {
  description = "CIDR of the DR region VPC."
  type        = string
  default     = "10.20.0.0/16"
}

variable "backup_schedule" {
  description = "AWS cron expression (UTC) for the daily backup."
  type        = string
  default     = "cron(0 5 * * ? *)"
}

variable "teardown_mode" {
  description = "Relax deletion guards (deletion protection, final snapshot, vault force-destroy) so the lab can be destroyed."
  type        = bool
  default     = false
}
