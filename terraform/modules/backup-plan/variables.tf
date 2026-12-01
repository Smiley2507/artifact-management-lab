variable "name" {
  description = "Backup plan name; also prefixes the backup IAM role."
  type        = string
}

variable "vault_name" {
  description = "Vault receiving the scheduled recovery points."
  type        = string
}

variable "schedule" {
  description = "AWS cron expression (UTC) for the backup rule."
  type        = string
  default     = "cron(0 5 * * ? *)"
}

variable "retention_days" {
  description = "Days to keep recovery points in the source vault."
  type        = number
  default     = 7
}

variable "copy_destination_vault_arn" {
  description = "Vault in another region that receives a copy of every recovery point."
  type        = string
}

variable "copy_retention_days" {
  description = "Days to keep copies in the destination vault."
  type        = number
  default     = 14
}

variable "selection_tag" {
  description = "Resources carrying this tag are backed up by the plan."
  type = object({
    key   = string
    value = string
  })
}
