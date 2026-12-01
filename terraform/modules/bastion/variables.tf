variable "name" {
  description = "Name prefix for the bastion and its endpoints."
  type        = string
}

variable "vpc_id" {
  description = "VPC hosting the bastion."
  type        = string
}

variable "vpc_cidr" {
  description = "VPC CIDR; the bastion may reach PostgreSQL anywhere inside it."
  type        = string
}

variable "subnet_ids" {
  description = "Private subnets for the interface endpoints; the bastion uses the first."
  type        = list(string)
}

variable "route_table_ids" {
  description = "Private route tables that get the S3 gateway endpoint."
  type        = list(string)
}
