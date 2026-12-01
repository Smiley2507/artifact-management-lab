variable "name" {
  description = "Backup vault name."
  type        = string
}

variable "min_retention_days" {
  description = "Vault lock: recovery points cannot be deleted before this age."
  type        = number
  default     = 7
}

variable "max_retention_days" {
  description = "Vault lock: longest retention a backup or copy rule may set."
  type        = number
  default     = 35
}

variable "force_destroy" {
  description = "Delete remaining recovery points when the vault is destroyed."
  type        = bool
  default     = false
}
