variable "identifier" {
  description = "Name used for the DB instance, subnet group, security group and KMS alias."
  type        = string
}

variable "create_instance" {
  description = "Create the DB instance. When false, only the landing zone (subnet group, security group) is created for a later restore."
  type        = bool
  default     = true
}

variable "vpc_id" {
  description = "VPC hosting the database."
  type        = string
}

variable "subnet_ids" {
  description = "Private subnets for the DB subnet group."
  type        = list(string)
}

variable "allowed_security_group_ids" {
  description = "Security groups allowed to connect on 5432."
  type        = list(string)
  default     = []
}

variable "db_name" {
  description = "Initial database name."
  type        = string
  default     = "fincorp"
}

variable "engine_version" {
  description = "PostgreSQL major version."
  type        = string
  default     = "16"
}

variable "instance_class" {
  description = "RDS instance class."
  type        = string
  default     = "db.t4g.micro"
}

variable "deletion_protection" {
  description = "Block deletion of the DB instance."
  type        = bool
  default     = true
}

variable "skip_final_snapshot" {
  description = "Skip the final snapshot when Terraform destroys the instance."
  type        = bool
  default     = false
}

variable "backup_tags" {
  description = "Tags on the DB instance that AWS Backup selections match on."
  type        = map(string)
  default     = {}
}
