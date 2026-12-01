locals {
  backup_tag = { key = "Backup", value = "daily-cross-region" }
}

data "aws_availability_zones" "primary" {
  state = "available"
}

data "aws_availability_zones" "dr" {
  provider = aws.dr
  state    = "available"
}

module "vpc_primary" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.9"

  name            = "${var.project}-primary"
  cidr            = var.primary_vpc_cidr
  azs             = slice(data.aws_availability_zones.primary.names, 0, 2)
  private_subnets = [for i in range(2) : cidrsubnet(var.primary_vpc_cidr, 8, i)]
}

module "vpc_dr" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.9"

  providers = {
    aws = aws.dr
  }

  name            = "${var.project}-dr"
  cidr            = var.dr_vpc_cidr
  azs             = slice(data.aws_availability_zones.dr.names, 0, 2)
  private_subnets = [for i in range(2) : cidrsubnet(var.dr_vpc_cidr, 8, i)]
}

module "bastion_primary" {
  source = "../../modules/bastion"

  name            = var.project
  vpc_id          = module.vpc_primary.vpc_id
  vpc_cidr        = var.primary_vpc_cidr
  subnet_ids      = module.vpc_primary.private_subnets
  route_table_ids = module.vpc_primary.private_route_table_ids
}

module "bastion_dr" {
  source = "../../modules/bastion"

  providers = {
    aws = aws.dr
  }

  name            = var.project
  vpc_id          = module.vpc_dr.vpc_id
  vpc_cidr        = var.dr_vpc_cidr
  subnet_ids      = module.vpc_dr.private_subnets
  route_table_ids = module.vpc_dr.private_route_table_ids
}

module "db_primary" {
  source = "../../modules/rds"

  identifier                 = "${var.project}-db"
  vpc_id                     = module.vpc_primary.vpc_id
  subnet_ids                 = module.vpc_primary.private_subnets
  allowed_security_group_ids = [module.bastion_primary.security_group_id]
  deletion_protection        = !var.teardown_mode
  skip_final_snapshot        = var.teardown_mode
  backup_tags                = { (local.backup_tag.key) = local.backup_tag.value }
}

module "db_dr" {
  source = "../../modules/rds"

  providers = {
    aws = aws.dr
  }

  identifier                 = "${var.project}-db"
  create_instance            = false
  vpc_id                     = module.vpc_dr.vpc_id
  subnet_ids                 = module.vpc_dr.private_subnets
  allowed_security_group_ids = [module.bastion_dr.security_group_id]
}

module "vault_primary" {
  source = "../../modules/backup-vault"

  name          = "${var.project}-primary"
  force_destroy = var.teardown_mode
}

module "vault_dr" {
  source = "../../modules/backup-vault"

  providers = {
    aws = aws.dr
  }

  name          = "${var.project}-dr"
  force_destroy = var.teardown_mode
}

module "backup_plan" {
  source = "../../modules/backup-plan"

  name                       = "${var.project}-db"
  vault_name                 = module.vault_primary.name
  schedule                   = var.backup_schedule
  retention_days             = 7
  copy_destination_vault_arn = module.vault_dr.arn
  copy_retention_days        = 14
  selection_tag              = local.backup_tag
}
